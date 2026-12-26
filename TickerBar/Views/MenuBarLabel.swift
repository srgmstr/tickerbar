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
                fontSize: CGFloat(service.menuBarFontSize),
                isDark: colorScheme == .dark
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

/// Draws the menu bar price columns. Each column is a small marker (price
/// against the previous update) followed by a three-digit price (colored
/// against the previous day's close).
@MainActor
enum PriceColumnsRenderer {
    static func image(
        columns: [StockService.MenuBarColumn],
        includeExtendedHours: Bool,
        fontSize: CGFloat,
        isDark: Bool
    ) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .medium)
        let markerWidth = max(3, (fontSize * 0.25).rounded())
        let markerHeight = ceil(font.capHeight) + 2
        let markerGap = markerWidth
        let columnGap = (fontSize * 0.8).rounded()

        let texts = columns.map { column in
            let direction = column.stock?.directionFromPreviousDayClose(includeExtendedHours: includeExtendedHours)
            let price = column.stock?.displayQuote(includeExtendedHours: includeExtendedHours).price
            return NSAttributedString(string: price.map(ThreeDigitPrice.string) ?? "—", attributes: [
                .font: font,
                .foregroundColor: color(for: direction ?? .unchanged, isDark: isDark)
            ])
        }

        // Every column reserves the width of a full price, so columns stay put
        // when a price gains or loses its separator.
        let fullPrice = NSAttributedString(string: "0k00", attributes: [.font: font])
        let textWidth = ceil(max(fullPrice.size().width, texts.map { $0.size().width }.max() ?? 0))
        let columnWidth = markerWidth + markerGap + textWidth
        let textHeight = fullPrice.size().height
        let width = columnWidth * CGFloat(columns.count) + columnGap * CGFloat(max(0, columns.count - 1))
        let height = max(22, ceil(textHeight))

        let textY = (height - textHeight) / 2
        // Center the marker on the digits, which stand on the baseline.
        let digitsCenter = textY - font.descender + font.capHeight / 2
        let markerY = (digitsCenter - markerHeight / 2).rounded()
        let ticks = columns.map(\.tick)
        let markerColors = ticks.map { tick in
            switch tick {
            case .updated(let direction): color(for: direction, isDark: isDark)
            case .stale: color(for: .unchanged, isDark: isDark)
            }
        }

        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            for index in texts.indices {
                let x = CGFloat(index) * (columnWidth + columnGap)
                let marker = NSRect(x: x, y: markerY, width: markerWidth, height: markerHeight)
                markerColors[index].set()
                if ticks[index] == .stale {
                    let outline = NSBezierPath(rect: marker.insetBy(dx: 0.5, dy: 0.5))
                    outline.lineWidth = 1
                    outline.stroke()
                } else {
                    marker.fill()
                }
                texts[index].draw(at: NSPoint(x: x + markerWidth + markerGap, y: textY))
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    /// Fixed shades per menu bar appearance. The standard system green and red
    /// are too pale to read as text on a light menu bar.
    private static func color(for direction: PriceDirection, isDark: Bool) -> NSColor {
        let (red, green, blue): (CGFloat, CGFloat, CGFloat) = switch (direction, isDark) {
        case (.up, true): (48, 209, 88)
        case (.down, true): (255, 69, 58)
        case (.unchanged, true): (152, 152, 157)
        case (.up, false): (20, 122, 50)
        case (.down, false): (200, 30, 25)
        case (.unchanged, false): (105, 105, 110)
        }
        return NSColor(srgbRed: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
    }
}
