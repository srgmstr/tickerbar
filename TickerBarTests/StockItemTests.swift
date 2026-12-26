import XCTest
@testable import TickerBar

final class StockItemTests: XCTestCase {

    func testInitialization() {
        let stock = StockItem(
            symbol: "AAPL",
            name: "Apple Inc.",
            price: 185.23,
            previousClose: 183.00
        )
        XCTAssertEqual(stock.symbol, "AAPL")
        XCTAssertEqual(stock.name, "Apple Inc.")
        XCTAssertEqual(stock.price, 185.23)
        XCTAssertEqual(stock.previousClose, 183.00)
    }

    func testChangePositive() {
        let stock = StockItem(symbol: "AAPL", name: "Apple", price: 185.23, previousClose: 183.00)
        XCTAssertEqual(stock.change, 2.23, accuracy: 0.01)
    }

    func testChangeNegative() {
        let stock = StockItem(symbol: "AAPL", name: "Apple", price: 180.00, previousClose: 183.00)
        XCTAssertEqual(stock.change, -3.00, accuracy: 0.01)
    }

    func testChangePercent() {
        let stock = StockItem(symbol: "AAPL", name: "Apple", price: 185.23, previousClose: 183.00)
        let expectedPercent = (2.23 / 183.00) * 100
        XCTAssertEqual(stock.changePercent, expectedPercent, accuracy: 0.01)
    }

    func testChangePercentNegative() {
        let stock = StockItem(symbol: "TSLA", name: "Tesla", price: 240.00, previousClose: 250.00)
        let expectedPercent = (-10.0 / 250.0) * 100
        XCTAssertEqual(stock.changePercent, expectedPercent, accuracy: 0.01)
    }

    func testIsPositiveChange() {
        let up = StockItem(symbol: "A", name: "A", price: 10, previousClose: 9)
        let down = StockItem(symbol: "B", name: "B", price: 8, previousClose: 9)
        let flat = StockItem(symbol: "C", name: "C", price: 9, previousClose: 9)
        XCTAssertTrue(up.isPositive)
        XCTAssertFalse(down.isPositive)
        XCTAssertTrue(flat.isPositive) // zero is treated as non-negative
    }

    func testMenuBarText() {
        let stock = StockItem(symbol: "AAPL", name: "Apple", price: 185.23, previousClose: 183.00)
        let text = stock.menuBarText
        XCTAssertTrue(text.contains("AAPL"))
        XCTAssertTrue(text.contains("$185.23"))
        XCTAssertTrue(text.contains("▲"))
    }

    func testMenuBarTextNegative() {
        let stock = StockItem(symbol: "TSLA", name: "Tesla", price: 240.00, previousClose: 250.00)
        let text = stock.menuBarText
        XCTAssertTrue(text.contains("▼"))
    }

    func testZeroPreviousCloseDoesNotCrash() {
        let stock = StockItem(symbol: "X", name: "X", price: 10, previousClose: 0)
        XCTAssertEqual(stock.changePercent, 0.0)
    }

    // MARK: - Extended-hours display

    func testDisplayQuoteUsesRegularPriceWhenExtendedHoursDisabled() {
        var stock = StockItem(symbol: "AAPL", name: "Apple", price: 100, previousClose: 95)
        stock.marketState = "POST"
        stock.postMarketPrice = 102
        stock.postMarketChange = 2
        stock.postMarketChangePercent = 2

        let quote = stock.displayQuote(includeExtendedHours: false)

        XCTAssertEqual(quote.price, 100)
        XCTAssertEqual(quote.change, 5)
        XCTAssertEqual(quote.session, .regular)
    }

    func testDisplayQuoteSelectsPreAndPostMarketValues() {
        var stock = StockItem(symbol: "AAPL", name: "Apple", price: 100, previousClose: 95)
        stock.marketState = "PRE"
        stock.preMarketPrice = 98
        stock.preMarketChange = -2
        stock.preMarketChangePercent = -2

        var quote = stock.displayQuote(includeExtendedHours: true)
        XCTAssertEqual(quote.price, 98)
        XCTAssertEqual(quote.change, -2)
        XCTAssertEqual(quote.changePercent, -2)
        XCTAssertEqual(quote.session, .preMarket)

        stock.marketState = "POST"
        stock.postMarketPrice = 103
        stock.postMarketChange = 3
        stock.postMarketChangePercent = 3

        quote = stock.displayQuote(includeExtendedHours: true)
        XCTAssertEqual(quote.price, 103)
        XCTAssertEqual(quote.change, 3)
        XCTAssertEqual(quote.changePercent, 3)
        XCTAssertEqual(quote.session, .postMarket)
    }

    func testOvernightQuoteRequiresUnifiedExtendedPrice() {
        var stock = StockItem(symbol: "AAPL", name: "Apple", price: 100, previousClose: 95)
        stock.marketState = "POSTPOST"
        stock.postMarketPrice = 103

        XCTAssertEqual(stock.displayQuote(includeExtendedHours: true).session, .regular)

        stock.extendedMarketPrice = 101
        stock.extendedMarketChange = 1
        stock.extendedMarketChangePercent = 1

        let quote = stock.displayQuote(includeExtendedHours: true)
        XCTAssertEqual(quote.price, 101)
        XCTAssertEqual(quote.change, 1)
        XCTAssertEqual(quote.session, .overnight)
    }

    func testExtendedQuoteUsesSubUnitCurrencyScaling() {
        var stock = StockItem(
            symbol: "VOD.L",
            name: "Vodafone",
            price: 250,
            previousClose: 240,
            currency: "GBX"
        )
        stock.marketState = "POST"
        stock.postMarketPrice = 255
        stock.postMarketChange = 5

        let quote = stock.displayQuote(includeExtendedHours: true)

        XCTAssertEqual(quote.price, 2.55, accuracy: 0.0001)
        XCTAssertEqual(quote.change, 0.05, accuracy: 0.0001)
    }

    // MARK: - CurrencyUnit + sub-unit scaling

    func testCurrencyUnitSubUnitDetection() {
        XCTAssertTrue(CurrencyUnit.isSubUnit("GBp"))
        XCTAssertTrue(CurrencyUnit.isSubUnit("GBX"))
        XCTAssertTrue(CurrencyUnit.isSubUnit("gbx"))
        XCTAssertTrue(CurrencyUnit.isSubUnit("ILA"))
        XCTAssertFalse(CurrencyUnit.isSubUnit("GBP"))
        XCTAssertFalse(CurrencyUnit.isSubUnit("USD"))
        XCTAssertFalse(CurrencyUnit.isSubUnit(nil))
    }

    func testCurrencyUnitDivisor() {
        XCTAssertEqual(CurrencyUnit.subUnitDivisor("GBX"), 100)
        XCTAssertEqual(CurrencyUnit.subUnitDivisor("USD"), 1)
        XCTAssertEqual(CurrencyUnit.subUnitDivisor(nil), 1)
    }

    func testCurrencyUnitMajorUnitCode() {
        XCTAssertEqual(CurrencyUnit.majorUnitCode("GBp"), "GBP")
        XCTAssertEqual(CurrencyUnit.majorUnitCode("GBX"), "GBP")
        XCTAssertEqual(CurrencyUnit.majorUnitCode("ILA"), "ILS")
        XCTAssertEqual(CurrencyUnit.majorUnitCode("eur"), "EUR")
        XCTAssertEqual(CurrencyUnit.majorUnitCode(nil), "USD")
    }

    func testSubUnitDisplayPriceScaling() {
        let pence = StockItem(symbol: "VOD.L", name: "Vodafone", price: 250.0, previousClose: 240.0, currency: "GBX")
        XCTAssertEqual(pence.displayPrice, 2.50, accuracy: 0.0001)
        XCTAssertEqual(pence.displayChange, 0.10, accuracy: 0.0001)
        XCTAssertEqual(pence.currencySymbol, "£")
    }

    func testNonSubUnitDisplayPriceUnchanged() {
        let usd = StockItem(symbol: "AAPL", name: "Apple", price: 185.0, previousClose: 183.0, currency: "USD")
        XCTAssertEqual(usd.displayPrice, 185.0, accuracy: 0.0001)
    }

    // MARK: - PortfolioCalculator (pure)

    func testPortfolioCalculatorValueAndGain() {
        let stocks = [StockItem(symbol: "AAPL", name: "Apple", price: 130, previousClose: 130, currency: "USD")]
        let holdings: [String: [StockService.Holding]] = [
            "AAPL": [StockService.Holding(kind: .purchase, shares: 10, costBasis: 100)]
        ]
        XCTAssertEqual(PortfolioCalculator.totalValue(stocks: stocks, holdings: holdings, baseCurrency: "USD", rates: [:]), 1300, accuracy: 0.001)
        XCTAssertEqual(PortfolioCalculator.gain(stocks: stocks, holdings: holdings, baseCurrency: "USD", rates: [:]), 300, accuracy: 0.001)
    }

    func testPortfolioPositionsMatchTotalAndCostedGain() throws {
        let stocks = [
            StockItem(symbol: "AAPL", name: "Apple", price: 150, previousClose: 150, currency: "USD"),
            StockItem(symbol: "7203.T", name: "Toyota", price: 3000, previousClose: 3000, currency: "JPY")
        ]
        let holdings: [String: [StockService.Holding]] = [
            "AAPL": [
                StockService.Holding(kind: .rsu, shares: 50, costBasis: nil),
                StockService.Holding(kind: .purchase, shares: 10, costBasis: 80)
            ],
            "7203.T": [
                StockService.Holding(kind: .purchase, shares: 10, costBasis: 2000)
            ]
        ]
        let rates = ["JPY": 0.0067]

        let positions = PortfolioCalculator.positions(
            stocks: stocks,
            holdings: holdings,
            baseCurrency: "USD",
            rates: rates
        )

        XCTAssertEqual(positions.map(\.stock.symbol), ["AAPL", "7203.T"])
        let apple = try XCTUnwrap(positions.first)
        XCTAssertEqual(apple.shares, 60, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(apple.value), 9000, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(apple.gain), 700, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(apple.gainPercent), 87.5, accuracy: 0.001)

        let expandedTotal = positions.compactMap(\.value).reduce(0, +)
        XCTAssertEqual(
            expandedTotal,
            PortfolioCalculator.totalValue(stocks: stocks, holdings: holdings, baseCurrency: "USD", rates: rates),
            accuracy: 0.001
        )
    }

    func testPortfolioCalculatorExcludesMissingRate() {
        let stocks = [StockItem(symbol: "7203.T", name: "Toyota", price: 3000, previousClose: 3000, currency: "JPY")]
        let holdings: [String: [StockService.Holding]] = [
            "7203.T": [StockService.Holding(kind: .purchase, shares: 10, costBasis: 2000)]
        ]
        XCTAssertEqual(PortfolioCalculator.totalValue(stocks: stocks, holdings: holdings, baseCurrency: "USD", rates: [:]), 0, accuracy: 0.001)
        XCTAssertTrue(PortfolioCalculator.hasUnconverted(stocks: stocks, holdings: holdings, baseCurrency: "USD", rates: [:]))

        let positions = PortfolioCalculator.positions(
            stocks: stocks,
            holdings: holdings,
            baseCurrency: "USD",
            rates: [:]
        )
        XCTAssertEqual(positions.count, 1)
        XCTAssertEqual(positions[0].shares, 10, accuracy: 0.001)
        XCTAssertNil(positions[0].value)
        XCTAssertNil(positions[0].gain)
    }

    // MARK: - Three-digit prices

    func testThreeDigitPrice() {
        let cases: [(Double, String)] = [
            // Requested examples
            (5.02, "5.02"), (50.2, "50.2"), (502, "502"), (5024, "5k02"), (50246, "50k2"),
            // Extra digits are rounded, not cut
            (5026, "5k03"), (5.025, "5.03"), (102.4, "102"),
            // Always three digits
            (5, "5.00"), (50, "50.0"), (5000, "5k00"), (50000, "50k0"),
            // Rounding that adds a digit
            (9.996, "10.0"), (99.96, "100"), (999.6, "1k00"), (9996, "10k0"),
            (99960, "100k"), (999_600, "1M00"), (0.9996, "1.00"),
            // Outside the examples' range
            (502_463, "502k"), (5_024_631, "5M02"), (0.502, ".502"), (0.0214, ".021"),
            (0.0004, "<.001"), (0, "0.00"), (-37.63, "-37.6"),
        ]
        for (price, expected) in cases {
            XCTAssertEqual(ThreeDigitPrice.string(price), expected, "\(price)")
        }
    }

    // MARK: - Price direction

    func testPriceDirection() {
        XCTAssertEqual(PriceDirection(from: 100, to: 100.01), .up)
        XCTAssertEqual(PriceDirection(from: 100, to: 99.99), .down)
        XCTAssertEqual(PriceDirection(from: 100, to: 100), .unchanged)
        XCTAssertEqual(PriceDirection(from: 255.31, to: 255.30999755859375), .unchanged)
    }

    func testDirectionFromPreviousDayCloseInRegularSession() {
        func direction(_ price: Double) -> PriceDirection {
            StockItem(symbol: "A", name: "A", price: price, previousClose: 100)
                .directionFromPreviousDayClose(includeExtendedHours: false)
        }
        XCTAssertEqual(direction(100.2), .up)
        XCTAssertEqual(direction(99.8), .down)
        XCTAssertEqual(direction(100), .unchanged)
    }

    func testAfterHoursDirectionUsesPreviousDayClose() {
        // Down 1 after hours, but still above yesterday's close.
        var stock = StockItem(symbol: "A", name: "A", price: 105, previousClose: 100)
        stock.marketState = "POST"
        stock.postMarketPrice = 104
        stock.postMarketChange = -1
        XCTAssertEqual(stock.directionFromPreviousDayClose(includeExtendedHours: true), .up)
    }

    func testPreMarketDirectionUsesLastSessionClose() {
        // Before the open, `price` is yesterday's close and `previousClose`
        // is the close of the day before.
        var stock = StockItem(symbol: "A", name: "A", price: 105, previousClose: 100)
        stock.marketState = "PRE"
        stock.preMarketPrice = 104
        stock.preMarketChange = -1
        XCTAssertEqual(stock.directionFromPreviousDayClose(includeExtendedHours: true), .down)
    }

    func testDirectionWithoutPreviousCloseIsUnchanged() {
        let stock = StockItem(symbol: "A", name: "A", price: 105, previousClose: 0)
        XCTAssertEqual(stock.directionFromPreviousDayClose(includeExtendedHours: false), .unchanged)
    }
}
