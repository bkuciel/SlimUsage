import SwiftUI

/// One column of the menu bar strip, drawn in black for a template image.
struct MenuBarColumnView: View {
    private typealias Layout = MenuBarStripLayout
    let column: MenuBarStripLayout.Column

    var body: some View {
        switch column.style {
        case .percentages:
            beside { text }
        case .bars:
            beside {
                VStack(spacing: 3) {
                    ForEach(column.items) { MenuBarBar(item: $0, length: column.width, thickness: column.items.count == 1 ? 5 : 4) }
                }
            }
        case .verticalBars:
            beside {
                HStack(spacing: Layout.verticalBarGap) {
                    ForEach(column.items) { MenuBarBar(item: $0, length: 16, thickness: Layout.verticalBarWidth, isVertical: true) }
                }
            }
        case .barsBelowIcon:
            barsBelowIcon
        case .rings:
            HStack(spacing: 2) {
                rings
                if let badge = column.mark?.badge { AccountBadge(text: badge).compositingGroup() }
            }
        case .stackedRows:
            VStack(alignment: .leading, spacing: 1) {
                ForEach(column.rows) { row($0) }
            }
        }
    }

    private func beside(@ViewBuilder _ value: () -> some View) -> some View {
        HStack(spacing: column.markGap) {
            if let provider = column.mark {
                let overhang = AccountBadge.overhang(for: provider.badge)
                badgedMark(provider)
                    .padding(.trailing, overhang.width)
                    .padding(.vertical, overhang.height)
            }
            value()
        }
    }

    private var text: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(column.items) { item in
                Text(item.value).fixedSize()
                    .frame(height: column.items.count == 2 ? 10 : nil)
            }
        }
        .font(Font(column.font))
        .frame(width: column.width, alignment: .trailing)
    }

    /// The fixed height keeps icons level when only some accounts have a second bar.
    private var barsBelowIcon: some View {
        VStack(spacing: 1.5) {
            if let provider = column.mark { badgedMark(provider) }
            ForEach(column.items) { MenuBarBar(item: $0, length: column.width, thickness: 2.5) }
        }
        .frame(width: column.width)
        .frame(height: 20, alignment: column.mark == nil ? .bottom : .top)
        .padding(.trailing, AccountBadge.overhang(for: column.mark?.badge).width)
    }

    /// The first reading is the outer ring.
    private var rings: some View {
        ZStack {
            ForEach(Array(column.items.enumerated()), id: \.element.id) { index, item in
                let side: CGFloat = index == 0 ? 19.6 : 14.4
                Circle().stroke(lineWidth: 1.8).opacity(MenuBarBar.trackOpacity)
                    .frame(width: side, height: side)
                Circle().trim(from: 0, to: item.fraction ?? 0)
                    .stroke(lineWidth: 1.8)
                    .rotationEffect(.degrees(-90))
                    .frame(width: side, height: side)
            }
            if let provider = column.mark { mark(provider, side: 10) }
        }
        .frame(width: Layout.ringSide, height: Layout.ringSide)
    }

    private func row(_ row: MenuBarStripLayout.Row) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 2) {
                if let provider = row.mark {
                    mark(provider, side: Layout.rowMarkSize)
                    if let badge = provider.badge { AccountBadge(text: badge).compositingGroup() }
                }
            }
            .frame(width: Layout.rowMarkSize + Layout.badgeWidth(row.mark), alignment: .leading)
            .padding(.trailing, Layout.rowMarkGap)
            if row.items[0].fraction == nil {
                Text(row.items[0].value).font(Font(column.font)).fixedSize()
            } else {
                VStack(spacing: 1.5) {
                    ForEach(row.items) { MenuBarBar(item: $0, length: row.width, thickness: row.items.count == 1 ? 4 : 2.5) }
                }
            }
        }
        .frame(height: 10)
    }

    private func badgedMark(_ provider: Provider) -> some View {
        let overhang = AccountBadge.overhang(for: provider.badge)
        return mark(provider, side: column.markSize)
            .overlay(alignment: .bottomTrailing) {
                if let badge = provider.badge {
                    AccountBadge(text: badge)
                        .offset(x: overhang.width, y: column.style == .barsBelowIcon ? 0 : overhang.height)
                }
            }
            .compositingGroup()
    }

    private func mark(_ provider: Provider, side: CGFloat) -> some View {
        Image(nsImage: ProviderMarks.image(for: provider.icon, side: side, inset: 0.04))
            .renderingMode(.template)
    }
}

private struct MenuBarBar: View {
    static let trackOpacity = 0.25

    let item: MenuBarContent.Item
    let length: CGFloat
    let thickness: CGFloat
    var isVertical = false

    /// Any use stays visible, however small.
    private var filled: CGFloat {
        guard let fraction = item.fraction, fraction > 0 else { return 0 }
        return max(1, length * fraction)
    }

    var body: some View {
        Rectangle().opacity(Self.trackOpacity)
            .overlay(alignment: isVertical ? .bottom : .leading) {
                Rectangle().frame(width: isVertical ? thickness : filled, height: isVertical ? filled : thickness)
            }
            .frame(width: isVertical ? thickness : length, height: isVertical ? length : thickness)
            .clipShape(RoundedRectangle(cornerRadius: min(thickness / 2, 1.5)))
    }
}
