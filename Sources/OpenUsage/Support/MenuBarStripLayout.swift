import AppKit

/// Each account has one mark. Read down each pair, then across to the next column.
/// An unpaired last reading gets the larger type.
@MainActor
enum MenuBarStripLayout {
    typealias Item = MenuBarContent.Item
    nonisolated static let markSize: CGFloat = 16
    nonisolated static let markGap: CGFloat = 4

    static let barLength: CGFloat = 16
    static let barBelowLength: CGFloat = 15
    static let verticalBarWidth: CGFloat = 4
    static let verticalBarGap: CGFloat = 2
    static let ringSide: CGFloat = 22
    static let rowMarkSize: CGFloat = 9.5
    static let rowMarkGap: CGFloat = 2.5
    static let rowBarLength: CGFloat = 20

    /// One line of `.stackedRows`: up to two bars, or one text value.
    struct Row: Identifiable {
        let items: [Item]
        let mark: Provider?
        let width: CGFloat

        var id: String { items[0].id }

        /// Rows without a mark keep its space, so bars line up.
        @MainActor var totalWidth: CGFloat {
            rowMarkSize + rowMarkGap + badgeWidth(mark) + width
        }
    }

    struct Column: Identifiable {
        let items: [Item]
        let mark: Provider?
        let gap: CGFloat
        let font: NSFont
        let width: CGFloat
        /// `.percentages` when a reading has nothing to draw, whatever style is chosen.
        var style: MenuBarStyle = .percentages
        var markSize: CGFloat = MenuBarStripLayout.markSize
        var markGap: CGFloat = MenuBarStripLayout.markGap
        /// Only for `.stackedRows`.
        var rows: [Row] = []

        var id: String { items[0].id }

        func hasSameAppearance(as other: Column) -> Bool {
            style == other.style && Self.sameMark(mark, other.mark) &&
                items.elementsEqual(other.items) { $0.value == $1.value && $0.fraction == $1.fraction } &&
                rows.elementsEqual(other.rows) { $0.items.count == $1.items.count && Self.sameMark($0.mark, $1.mark) }
        }

        private static func sameMark(_ one: Provider?, _ other: Provider?) -> Bool {
            one?.icon == other?.icon && one?.badge == other?.badge
        }

        @MainActor var totalWidth: CGFloat {
            switch style {
            case .stackedRows:
                return gap + (rows.map(\.totalWidth).max() ?? 0)
            case .rings:
                return gap + width + badgeWidth(mark)
            case .barsBelowIcon:
                return gap + width + AccountBadge.overhang(for: mark?.badge).width
            case .percentages, .bars, .verticalBars:
                guard let mark else { return gap + width }
                return gap + markSize + AccountBadge.overhang(for: mark.badge).width + markGap + width
            }
        }
    }

    /// Rings and rows put the badge beside the mark, which is too small to sit under it.
    static func badgeWidth(_ mark: Provider?) -> CGFloat {
        mark?.badge.map { AccountBadge.width(for: $0) + 2 } ?? 0
    }

    static func availableWidth(window: CGRect?, screen: CGRect?, rightOfNotch: CGRect?) -> CGFloat? {
        guard let window, let screen, !window.intersection(screen).isEmpty,
              window.maxY > screen.maxY - window.height else { return nil }
        return availableWidth(rightEdge: window.maxX, screen: screen, rightOfNotch: rightOfNotch)
    }

    /// A status item grows left from its right edge. Allow for the button's side margins
    /// and a small gap before the notch.
    static func availableWidth(rightEdge: CGFloat, screen: CGRect, rightOfNotch: CGRect?) -> CGFloat {
        let area = rightOfNotch ?? screen
        return max(0, min(rightEdge, area.maxX) - area.minX - 24)
    }

    private static func textWidth(_ items: [Item], font: NSFont) -> CGFloat {
        items.reduce(CGFloat.zero) { width, item in
            max(width, ceil((item.value as NSString).size(withAttributes: [.font: font]).width))
        }
    }

    private static let smallFont = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)

    private static func column(_ items: [Item], mark: Provider?, gap: CGFloat, style: MenuBarStyle) -> Column {
        let font: NSFont = items.count == 1 ? .monospacedDigitSystemFont(ofSize: 12, weight: .bold) : smallFont
        let draws = items.allSatisfy { $0.fraction != nil }
        let width: CGFloat? = switch style {
        case _ where !draws: nil
        case .bars: barLength
        case .verticalBars: CGFloat(items.count) * (verticalBarWidth + verticalBarGap) - verticalBarGap
        case .barsBelowIcon: barBelowLength
        case .rings: ringSide
        case .percentages, .stackedRows: nil
        }
        guard let width else {
            return Column(items: items, mark: mark, gap: gap, font: font, width: textWidth(items, font: font))
        }
        return Column(items: items, mark: mark, gap: gap, font: font, width: width, style: style,
                      markSize: style == .barsBelowIcon ? 12 : 14, markGap: 3)
    }

    static func columns(for content: MenuBarContent) -> [Column] {
        if content.style == .stackedRows { return stackedColumns(for: content) }
        let items = content.items
        let width = content.availableWidth
        let gaps: (account: CGFloat, reading: CGFloat) = content.style == .percentages ? (11, 5) : (8, 4)
        var columns: [Column] = []
        var used: CGFloat = content.updateAvailable ? markSize : 0
        var index = 0
        while index < items.count {
            let first = items[index]
            let sameAccount = index > 0 && items[index - 1].provider.id == first.provider.id
            let mark = sameAccount ? nil : first.provider
            let gap: CGFloat = used == 0 ? 0 : (sameAccount ? gaps.reading : gaps.account)
            // A pair can be narrower than its first value alone. Try the pair first.
            let hasPartner = index + 1 < items.count && items[index + 1].provider.id == first.provider.id
            let values = hasPartner ? [first, items[index + 1]] : [first]
            var next = column(values, mark: mark, gap: gap, style: content.style)
            if hasPartner && used + next.totalWidth > width {
                next = column([first], mark: mark, gap: gap, style: content.style)
            }
            guard used + next.totalWidth <= width else { break }
            columns.append(next)
            used += next.totalWidth
            index += next.items.count
            if next.items.count < values.count { break }
        }
        return columns
    }

    /// Two rows share each column, so two accounts take the width of one.
    private static func stackedColumns(for content: MenuBarContent) -> [Column] {
        let rows = rows(for: content.items)
        var columns: [Column] = []
        var used: CGFloat = content.updateAvailable ? markSize : 0
        for start in stride(from: 0, to: rows.count, by: 2) {
            let pair = Array(rows[start..<min(start + 2, rows.count)])
            func column(_ rows: [Row]) -> Column {
                Column(items: rows.flatMap(\.items), mark: rows[0].mark, gap: used == 0 ? 0 : 8, font: smallFont,
                       width: 0, style: .stackedRows, rows: rows)
            }
            var next = column(pair)
            if used + next.totalWidth > content.availableWidth { next = column([pair[0]]) }
            guard used + next.totalWidth <= content.availableWidth else { break }
            columns.append(next)
            used += next.totalWidth
            if next.rows.count < pair.count { break }
        }
        return columns
    }

    private static func rows(for items: [Item]) -> [Row] {
        var rows: [Row] = []
        var index = 0
        while index < items.count {
            let first = items[index]
            var values = [first]
            if first.fraction != nil, index + 1 < items.count, items[index + 1].provider.id == first.provider.id,
               items[index + 1].fraction != nil {
                values.append(items[index + 1])
            }
            // The top row of a column always names its account.
            let continues = index > 0 && items[index - 1].provider.id == first.provider.id && !rows.count.isMultiple(of: 2)
            rows.append(Row(items: values, mark: continues ? nil : first.provider,
                            width: first.fraction == nil ? textWidth(values, font: smallFont) : rowBarLength))
            index += values.count
        }
        return rows
    }
}
