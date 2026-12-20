import Foundation
import PostHog

@MainActor
protocol TelemetrySink: AnyObject {
    /// Starts or stops sending. Nothing may leave the Mac before the first `setEnabled(true)`.
    func setEnabled(_ enabled: Bool)
    func capture(_ event: String, _ properties: [String: Any])
    func flush()
}

@MainActor
final class PostHogTelemetrySink: TelemetrySink {
    /// The project token baked into the build: a client-side, write-only key that ships in every
    /// distributed binary, like any analytics SDK key, so it is safe to commit. The host is region-bound
    /// — an EU token will not ingest against the US host.
    private static let token = "phc_o5kYRcPuG4o7Q4sWr2AWo2Dw9h5w3HJpga2cV23u9G8y"
    private static let host = "https://eu.i.posthog.com"

    private var isSetUp = false

    func setEnabled(_ enabled: Bool) {
        guard enabled else {
            if isSetUp { PostHogSDK.shared.optOut() }
            return
        }
        guard !Self.token.isEmpty else { return }
        if !isSetUp { setUp() }
        PostHogSDK.shared.optIn()
    }

    /// Runs only once analytics is on, because setup itself contacts PostHog and installs the crash handler.
    private func setUp() {
        isSetUp = true
        let config = PostHogConfig(projectToken: Self.token, host: Self.host)
        config.personProfiles = .never
        config.preloadFeatureFlags = false
        config.captureApplicationLifecycleEvents = false
        config.captureScreenViews = false
        config.optOut = false
        config.disableGeoIp = true
        // NOTE: this local flag is necessary but NOT sufficient — posthog-ios also gates the integration
        // on a SERVER-side switch (remote config `errorTracking.autocaptureExceptions`). "Exception
        // autocapture" must be enabled in the PostHog project settings, and because the SDK reads it from
        // cache at init, capture arms on the *second* launch after enabling (first launch fetches+caches).
        config.errorTrackingConfig.autoCapture = true
        PostHogSDK.shared.setup(config)

        PostHogSDK.shared.register([
            "app_version": AppInfo.version,
            "os_version": ProcessInfo.processInfo.operatingSystemVersionString
        ])
        AppLog.info(.config, "telemetry initialized")
    }

    func capture(_ event: String, _ properties: [String: Any]) {
        guard isSetUp else { return }
        PostHogSDK.shared.capture(event, properties: properties)
    }

    func flush() {
        guard isSetUp else { return }
        PostHogSDK.shared.flush()
    }
}
