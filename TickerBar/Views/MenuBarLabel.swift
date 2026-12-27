import SwiftUI
import AppKit

struct MenuBarLabel: View {
    let service: StockService
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if service.menuBarLayout == .columns {
            columnsImage(service.menuBarColumns)
        } else if let stock = service.currentDisplayStock {
            if service.menuBarLayout == .twoLine {
                compactImage(stock)
            } else {
                normalText(stock)
            }
        } else {
            Text("⏳")
        }
    }

    // Columns: several prices side by side, digits only
    @ViewBuilder
    private func columnsImage(_ columns: [StockService.MenuBarColumn]) -> some View {
        if columns.isEmpty {
            Text("⏳")
        } else {
            Image(nsImage: PriceColumnsRenderer.image(
                columns: columns,
                includeExtendedHours: service.extendedHoursEnabled,
                fontSize: CGFloat(service.menuBarFontSize)
            ))
            .accessibilityLabel(Text(columnsDescription(columns)))
        }
    }

    // The image has no names in it and shows direction by color alone, so spell
    // both out for VoiceOver.
    private func columnsDescription(_ columns: [StockService.MenuBarColumn]) -> String {
        columns.map { column in
            let name = service.displayName(for: column.symbol)
            guard let stock = column.stock else { return "\(name) no price" }
            let quote = stock.displayQuote(includeExtendedHours: service.extendedHoursEnabled)
            let direction = switch stock.directionFromPreviousDayClose(includeExtendedHours: service.extendedHoursEnabled) {
            case .up: "up"
            case .down: "down"
            case .unchanged: "unchanged"
            }
            return "\(name) \(String(format: "%.2f", quote.price)) \(direction)"
        }
        .joined(separator: ", ")
    }

    // Compact: render two-line stacked layout as an NSImage
    // Line 1: AMZN
    // Line 2: 204.86 ▲
    @ViewBuilder
    private func compactImage(_ stock: StockItem) -> some View {
        let image = renderCompactImage(stock)
        Image(nsImage: image)
    }

    private func renderCompactImage(_ stock: StockItem) -> NSImage {
        let quote = stock.displayQuote(includeExtendedHours: service.extendedHoursEnabled)
        let arrow = quote.isPositive ? "▲" : "▼"
        let arrowColor: NSColor = quote.isPositive ? .systemGreen : .systemRed
        let textColor = NSColor.labelColor
        let displayName = service.displayName(for: stock.symbol)
        let currencySymbol = displayName == stock.symbol ? stock.currencySymbol : ""

        // Scale the compact two-line glyphs with the menu bar text size
        // (size 10 reproduces the historical defaults). Two stacked lines are
        // bounded by the menu bar height, so very large sizes are most effective
        // in normal (single-line) mode.
        let scale = CGFloat(service.menuBarFontSize) / 10
        let symbolFont = NSFont.systemFont(ofSize: 9 * scale, weight: .semibold)
        let priceFont = NSFont.monospacedDigitSystemFont(ofSize: 8 * scale, weight: .regular)
        let arrowFont = NSFont.systemFont(ofSize: 6 * scale, weight: .regular)
        let percentFont = NSFont.monospacedDigitSystemFont(ofSize: 7 * scale, weight: .regular)

        // Build line 1: symbol
        let line1 = NSAttributedString(string: displayName, attributes: [
            .font: symbolFont,
            .foregroundColor: textColor
        ])

        // Build line 2: price + arrow (+ optional percent)
        let line2 = NSMutableAttributedString()
        line2.append(NSAttributedString(string: "\(currencySymbol)\(String(format: "%.2f", quote.price))", attributes: [
            .font: priceFont,
            .foregroundColor: textColor
        ]))
        line2.append(NSAttributedString(string: " \(arrow)", attributes: [
            .font: arrowFont,
            .foregroundColor: arrowColor
        ]))
        if service.showPercentChange {
            line2.append(NSAttributedString(string: String(format: "%.1f%%", abs(quote.changePercent)), attributes: [
                .font: percentFont,
                .foregroundColor: arrowColor
            ]))
        }

        let line1Size = line1.size()
        let line2Size = line2.size()
        let width = max(line1Size.width, line2Size.width)
        let lineSpacing: CGFloat = 1
        let totalTextHeight = line1Size.height + lineSpacing + line2Size.height
        let height = max(22, ceil(totalTextHeight))
        let yOffset = (height - totalTextHeight) / 2

        let appearance = menuBarAppearance
        let image = NSImage(size: NSSize(width: ceil(width), height: height), flipped: false) { _ in
            appearance.performAsCurrentDrawingAppearance {
                // Line 2 at bottom (flipped=false means origin is bottom-left)
                line2.draw(at: NSPoint(
                    x: (width - line2Size.width) / 2,
                    y: yOffset
                ))
                // Line 1 on top
                line1.draw(at: NSPoint(
                    x: (width - line1Size.width) / 2,
                    y: yOffset + line2Size.height + lineSpacing
                ))
            }
            return true
        }

        image.isTemplate = false
        return image
    }

    // Normal: single-line "AAPL $150.00 ▲1.5%" rendered as NSImage for reliable color
    @ViewBuilder
    private func normalText(_ stock: StockItem) -> some View {
        let image = renderNormalImage(stock)
        Image(nsImage: image)
    }

    private func renderNormalImage(_ stock: StockItem) -> NSImage {
        let quote = stock.displayQuote(includeExtendedHours: service.extendedHoursEnabled)
        let arrow = quote.isPositive ? "▲" : "▼"
        let arrowColor: NSColor = quote.isPositive ? .systemGreen : .systemRed
        let textColor = NSColor.labelColor
        let displayName = service.displayName(for: stock.symbol)
        let currencySymbol = displayName == stock.symbol ? stock.currencySymbol : ""

        // Menu bar text size is user-configurable; size 10 reproduces the
        // historical default. Secondary glyphs scale proportionally.
        let size = CGFloat(service.menuBarFontSize)
        let symbolFont = NSFont.systemFont(ofSize: size, weight: .medium)
        let priceFont = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)
        let arrowFont = NSFont.systemFont(ofSize: size * 0.7, weight: .regular)
        let percentFont = NSFont.monospacedDigitSystemFont(ofSize: size * 0.9, weight: .regular)

        let str = NSMutableAttributedString()
        str.append(NSAttributedString(string: displayName, attributes: [
            .font: symbolFont,
            .foregroundColor: textColor
        ]))
        str.append(NSAttributedString(string: " \(currencySymbol)\(String(format: "%.2f", quote.price))", attributes: [
            .font: priceFont,
            .foregroundColor: textColor
        ]))
        str.append(NSAttributedString(string: " \(arrow)", attributes: [
            .font: arrowFont,
            .foregroundColor: arrowColor
        ]))
        if service.showPercentChange {
            str.append(NSAttributedString(string: String(format: "%.1f%%", abs(quote.changePercent)), attributes: [
                .font: percentFont,
                .foregroundColor: arrowColor
            ]))
        }

        let textSize = str.size()
        // Grow the canvas for larger fonts so taller text isn't clipped; never
        // shrink below the standard menu bar height.
        let height = max(22, ceil(textSize.height))
        let yOffset = (height - textSize.height) / 2

        let appearance = menuBarAppearance
        let image = NSImage(size: NSSize(width: ceil(textSize.width), height: height), flipped: false) { _ in
            appearance.performAsCurrentDrawingAppearance {
                str.draw(at: NSPoint(x: 0, y: yOffset))
            }
            return true
        }

        image.isTemplate = false
        return image
    }

    // The menu bar's appearance follows the wallpaper, not the system Light/Dark
    // setting, so NSApp.effectiveAppearance is wrong e.g. in Light mode with a
    // dark wallpaper. The label's color scheme tracks the menu bar itself, and
    // SwiftUI re-renders the label when it changes.
    private var menuBarAppearance: NSAppearance {
        NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua)!
    }
}

/// Draws the menu bar price columns. Each column is a three-digit price
/// (colored against the previous day's close) above a thin bar (colored
/// against the previous update).
@MainActor
enum PriceColumnsRenderer {
    static let height: CGFloat = 22
    private static let barHeight: CGFloat = 2
    private static let barGap: CGFloat = 2

    static func image(
        columns: [StockService.MenuBarColumn],
        includeExtendedHours: Bool,
        fontSize: CGFloat
    ) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .medium)
        let columnGap = (fontSize * 0.8).rounded()

        let texts = columns.map { column in
            let direction = column.stock?.directionFromPreviousDayClose(includeExtendedHours: includeExtendedHours)
            let price = column.stock?.displayQuote(includeExtendedHours: includeExtendedHours).price
            return NSAttributedString(string: price.map(ThreeDigitPrice.string) ?? "—", attributes: [
                .font: font,
                .foregroundColor: color(for: direction ?? .unchanged)
            ])
        }
        let ticks = columns.map(\.tick)

        // Every column reserves the width of a full price, so columns stay put
        // when a price gains or loses its separator.
        let fullPrice = NSAttributedString(string: "0k00", attributes: [.font: font])
        let columnWidth = ceil(max(fullPrice.size().width, texts.map { $0.size().width }.max() ?? 0))
        let width = columnWidth * CGFloat(columns.count) + columnGap * CGFloat(max(0, columns.count - 1))

        // Center digits and bar together. Prices have no descenders, so the
        // height of the digits is what counts, not the taller line box; this
        // is what lets the largest text size fit in the menu bar.
        let barY = ((height - font.capHeight - barGap - barHeight) / 2).rounded(.down)
        let baseline = barY + barHeight + barGap

        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            // Resolve the colors as the watchlist does, in the app's appearance
            // rather than the menu bar's, so that both show the same shades.
            NSApp.effectiveAppearance.performAsCurrentDrawingAppearance {
                for index in texts.indices {
                    let x = CGFloat(index) * (columnWidth + columnGap)
                    let textX = x + (columnWidth - texts[index].size().width) / 2
                    texts[index].draw(at: NSPoint(x: textX, y: baseline + font.descender))
                    drawBar(for: ticks[index], in: NSRect(x: x, y: barY, width: columnWidth, height: barHeight))
                }
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    /// A solid bar for a refreshed price, a dashed one when the refresh failed.
    private static func drawBar(for tick: PriceTick, in rect: NSRect) {
        switch tick {
        case .updated(let direction):
            color(for: direction).setFill()
            rect.fill()
        case .stale:
            color(for: .unchanged).setFill()
            let dash: CGFloat = 3
            for x in stride(from: rect.minX, to: rect.maxX, by: dash * 2) {
                NSRect(x: x, y: rect.minY, width: min(dash, rect.maxX - x), height: rect.height).fill()
            }
        }
    }

    /// The green, red and gray that the watchlist's charts show on screen.
    ///
    /// The charts use the system colors, but in Light mode they appear darker in
    /// the watchlist window than the same colors do in the menu bar (probably
    /// because the window is translucent). The Light values were measured from
    /// the charts on screen.
    private static func color(for direction: PriceDirection) -> NSColor {
        switch direction {
        case .up: chartGreen
        case .down: chartRed
        case .unchanged: .systemGray
        }
    }

    private static let chartGreen = chartColor(
        light: NSColor(displayP3Red: 36 / 255, green: 189 / 255, blue: 76 / 255, alpha: 1),
        dark: .systemGreen
    )
    private static let chartRed = chartColor(
        light: NSColor(displayP3Red: 241 / 255, green: 44 / 255, blue: 47 / 255, alpha: 1),
        dark: .systemRed
    )

    private static func chartColor(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        }
    }
}
