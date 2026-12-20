import Foundation

/// How the menu bar draws a reading that has a limit. Other readings always show as text.
enum MenuBarStyle: String, Codable, Hashable, Sendable, CaseIterable {
    case percentages
    case bars
    case verticalBars
    case barsBelowIcon
    case rings
    case stackedRows

    var label: String {
        switch self {
        case .percentages: String(localized: "Percentages")
        case .bars: String(localized: "Bars")
        case .verticalBars: String(localized: "Vertical Bars")
        case .barsBelowIcon: String(localized: "Bars Below Icon")
        case .rings: String(localized: "Rings")
        case .stackedRows: String(localized: "Stacked Rows")
        }
    }
}
