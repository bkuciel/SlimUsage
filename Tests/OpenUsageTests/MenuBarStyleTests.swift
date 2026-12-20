import AppKit
import XCTest
@testable import OpenUsage

@MainActor
final class MenuBarStyleTests: XCTestCase {
    private let drawn = MenuBarStyle.allCases.filter { $0 != .percentages }

    func testLayoutsSavedWithoutAStyleKeepTheirSettingsAndShowPercentages() throws {
        let defaults = isolatedDefaults()
        var saved = LayoutState()
        saved.menuBarLimit = .upToOne
        let data = try JSONEncoder().encode(saved)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("menuBarStyle"))
        defaults.set(data, forKey: LayoutPersistence.key)

        let layout = LayoutStore(registry: .mock, defaults: defaults)
        XCTAssertEqual(layout.menuBarLimit, .upToOne)
        XCTAssertEqual(layout.menuBarStyle, .percentages)
        layout.menuBarStyle = .barsBelowIcon
        XCTAssertEqual(LayoutStore(registry: .mock, defaults: defaults).menuBarStyle, .barsBelowIcon)
    }

    func testOnlyReadingsWithALimitCanBeDrawn() {
        var data = WidgetData(title: "Session", kind: .percent, used: 13.4, limit: 100)
        XCTAssertEqual(data.menuBarFraction, 0.13)
        data.displayMode = .remaining
        XCTAssertEqual(data.menuBarFraction, 0.87)
        data.hasData = false
        XCTAssertNil(data.menuBarFraction)
        XCTAssertNil(WidgetData(title: "Balance", kind: .dollars, used: 12).menuBarFraction)
    }

    func testEveryStyleIsNarrowerThanPercentagesAndFitsTheMenuBar() throws {
        let percentages = try image(.percentages, claudeAndGrok).size.width
        for style in drawn {
            for items in [claudeAndGrok, claudeAndGrok.map { badged($0, "A1") }] {
                let content = MenuBarContent(items: items, style: style)
                let size = try image(style, items).size
                let fitted = MenuBarStripLayout.columns(for: content).reduce(0) { $0 + $1.totalWidth }
                XCTAssertLessThanOrEqual(size.height, 22, "\(style)")
                XCTAssertLessThanOrEqual(size.width, fitted, "\(style)")
            }
            XCTAssertLessThan(try image(style, claudeAndGrok).size.width, percentages * 0.8, "\(style)")
        }
    }

    func testAReadingWithoutALimitStaysText() {
        for style in drawn where style != .stackedRows {
            let items = claudeAndGrok + [item("openrouter", .openrouter, "Balance", "$12", nil)]
            let columns = MenuBarStripLayout.columns(for: MenuBarContent(items: items, style: style))
            XCTAssertEqual(columns.map(\.style), [style, style, .percentages])
        }
        let rows = MenuBarStripLayout.columns(for: MenuBarContent(items: [
            item("claude", .claude, "Session", "—", nil), item("claude", .claude, "Weekly", "2%", 0.02),
        ], style: .stackedRows)).flatMap(\.rows)
        XCTAssertEqual(rows.map { $0.items.map(\.value) }, [["—"], ["2%"]])
    }

    func testStackedRowsPutTwoAccountsInOneColumn() {
        let items = claudeAndGrok + [item("codex", .codex, "Weekly", "40%", 0.4)]
        var content = MenuBarContent(items: items, style: .stackedRows)
        let columns = MenuBarStripLayout.columns(for: content)
        XCTAssertEqual(columns.map { $0.rows.map(\.items.count) }, [[2, 1], [1]])
        XCTAssertEqual(columns.flatMap(\.items), items)
        content.availableWidth = columns[0].totalWidth
        XCTAssertEqual(MenuBarStripLayout.columns(for: content).count, 1)
    }

    func testChangingStyleOrValueRedrawsAndTheTooltipKeepsExactValues() {
        let button = NSButton()
        var gate = StatusItemController.StripGate()
        gate.place(500, on: button)
        var content = MenuBarContent(items: claudeAndGrok, availableWidth: 500)
        var drawn = 0
        gate.show(content) { _ in drawn += 1 }
        for style in MenuBarStyle.allCases.dropFirst() {
            content.style = style
            gate.show(content) { _ in drawn += 1 }
        }
        XCTAssertEqual(drawn, MenuBarStyle.allCases.count)

        gate.show(content, on: button)
        content.style = .rings
        gate.show(content, on: button)
        XCTAssertEqual(button.toolTip?.components(separatedBy: "\n").count, 3)
        XCTAssertTrue(button.toolTip?.contains("Session 13%") == true)
        content.items = []
        gate.show(content, on: button)
        XCTAssertNil(button.toolTip)
    }

    private var claudeAndGrok: [MenuBarContent.Item] {
        [item("claude", .claude, "Session", "13%", 0.13), item("claude", .claude, "Weekly", "2%", 0.02),
         item("grok", .grok, "Weekly", "54%", 0.54)]
    }

    private func image(_ style: MenuBarStyle, _ items: [MenuBarContent.Item]) throws -> NSImage {
        let image = try XCTUnwrap(MenuBarStripRenderer.image(for: MenuBarContent(items: items, style: style)))
        if let folder = ProcessInfo.processInfo.environment["STYLE_DUMP"] {
            let name = "\(style)-\(items.count)\(items[0].provider.badge ?? "").tiff"
            try image.tiffRepresentation?.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
        }
        return image
    }

    private func item(_ id: String, _ kind: ProviderKind, _ label: String, _ value: String, _ fraction: Double?) -> MenuBarContent.Item {
        .init(id: "\(id).\(label)", provider: Provider(id: id, kind: kind), label: label, value: value, fraction: fraction)
    }

    private func badged(_ item: MenuBarContent.Item, _ badge: String) -> MenuBarContent.Item {
        .init(id: item.id, provider: Provider(id: item.provider.id, kind: item.provider.kind, badge: badge),
              label: item.label, value: item.value, fraction: item.fraction)
    }
}
