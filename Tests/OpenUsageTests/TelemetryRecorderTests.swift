import XCTest
@testable import OpenUsage

@MainActor
final class TelemetryRecorderTests: XCTestCase {
    private let snapshot = TelemetryConfigSnapshot(
        accounts: [Account(kind: .claude, label: "Claude"), Account(kind: .codex, label: "Codex")],
        enabledMetricIDs: ["claude.session", "codex.weekly"],
    )

    func testProviderAccountsEmitOncePerDayAcrossRestartsAndReflectCurrentAccounts() throws {
        let sink = RecordingTelemetrySink()
        let defaults = isolatedDefaults()
        var clock = day(25)
        let recorder = TelemetryRecorder(sink: sink, defaults: defaults, snapshot: { self.snapshot }, now: { clock })
        recorder.setEnabled(true)
        recorder.tick()
        recorder.tick()

        let restarted = TelemetryRecorder(
            sink: sink,
            defaults: defaults,
            snapshot: { TelemetryConfigSnapshot(accounts: [], enabledMetricIDs: []) },
            now: { clock }
        )
        restarted.tick()
        XCTAssertEqual(sink.events.map(\.name), ["app_daily_active", "provider_accounts_daily"])

        clock = day(26)
        restarted.tick()
        XCTAssertEqual(sink.events.map(\.name), [
            "app_daily_active", "provider_accounts_daily", "app_daily_active", "provider_accounts_daily"
        ])
        let latest = try XCTUnwrap(sink.events(named: "provider_accounts_daily").last)
        XCTAssertEqual(latest["install_id"] as? String, recorder.installID)
        XCTAssertTrue(try XCTUnwrap(latest["providers"] as? [[String: Any]]).isEmpty)
    }

    func testNothingIsSentUntilAnalyticsIsTurnedOnAndTheChoicePersists() {
        let sink = RecordingTelemetrySink()
        let defaults = isolatedDefaults()
        let recorder = TelemetryRecorder(sink: sink, defaults: defaults, snapshot: { self.snapshot }, now: { self.day(25) })
        XCTAssertFalse(recorder.isEnabled, "analytics needs an explicit yes")
        recorder.tick()
        XCTAssertTrue(sink.events.isEmpty)

        recorder.setEnabled(true)
        recorder.tick()
        XCTAssertEqual(sink.events.map(\.name), ["app_daily_active", "provider_accounts_daily"])
        XCTAssertEqual(sink.events[0].properties["install_id"] as? String, recorder.installID)
        XCTAssertEqual(sink.events[0].properties["enabled_providers"] as? [String], ["claude", "codex"])

        recorder.setEnabled(false)
        XCTAssertEqual(sink.enabledChanges, [false, true, false], "crash reports follow the same switch")
        let restarted = TelemetryRecorder(sink: sink, defaults: defaults, snapshot: { self.snapshot }, now: { self.day(26) })
        restarted.tick()
        XCTAssertFalse(restarted.isEnabled)
        XCTAssertEqual(sink.events.count, 2, "turning analytics off must stop the daily ping too")
    }

    func testTogglingAnalyticsTheSameDayDoesNotSendTwice() {
        let sink = RecordingTelemetrySink()
        let recorder = TelemetryRecorder(
            sink: sink, defaults: isolatedDefaults(), snapshot: { self.snapshot }, now: { self.day(25) }
        )
        recorder.setEnabled(true)
        recorder.tick()
        recorder.setEnabled(false)
        recorder.setEnabled(true)
        recorder.tick()
        XCTAssertEqual(sink.events.map(\.name), ["app_daily_active", "provider_accounts_daily"])
    }

    private func day(_ d: Int) -> Date {
        var c = DateComponents()
        c.year = 2026; c.month = 6; c.day = d; c.hour = 12
        return Calendar.current.date(from: c)!
    }

}
