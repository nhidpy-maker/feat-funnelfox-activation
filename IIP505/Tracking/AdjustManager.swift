import Foundation
import AdjustSdk
import AppTrackingTransparency
import Combine
import RevenueCat

/// Adjust SDK lifecycle + ATT request coordinator.
///
/// - `initialize()` runs at app launch — SDK queues outbound data until ATT consent decided.
/// - `requestAttIfNeeded()` uses Adjust's wrapper which atomically calls the native ATT API
///   and updates the SDK's internal consent flag. Idempotent via `hasRequestAtt`.
@MainActor
final class AdjustManager: NSObject, ObservableObject, AdjustDelegate {
    static let shared = AdjustManager()

    @Published private(set) var adjustId: String?
    @Published private(set) var attribution: ADJAttribution?
    @Published private(set) var attStatus: ATTrackingManager.AuthorizationStatus
    @Published private(set) var isReady: Bool = false

    private var hasRequestAtt = false
    private var attStartTime: Date?
    private var adjustSyncTask: Task<Void, Never>?

    override private init() {
        self.attStatus = ATTrackingManager.trackingAuthorizationStatus
        super.init()
    }

    // MARK: - Lifecycle

    private func attStatusText(_ status: ATTrackingManager.AuthorizationStatus) -> String {
        switch status {
        case .notDetermined: return "notDetermined"
        case .restricted:    return "restricted"
        case .denied:        return "denied"
        case .authorized:    return "authorized"
        @unknown default:    return "unknown(\(status.rawValue))"
        }
    }

    func initialize() {
        let current = ATTrackingManager.trackingAuthorizationStatus
        print("[ATT] initialize — current=\(attStatusText(current))")
        let cfg = ADJConfig(
            appToken: AppSecrets.adjustToken,
            environment: AppSecrets.adjustEnvironment
        )
        cfg?.delegate = self
        cfg?.logLevel = .info
        cfg?.enableLinkMe()
        Adjust.initSdk(cfg)

        getAdjustIdAndSync()

        Task {
            if await Adjust.attribution() != nil {
                self.isReady = true
            }
        }
    }

    /// Non-blocking fire-and-forget. Use only when you don't need to await the result.
    func requestAttIfNeeded() {
        guard !hasRequestAtt else { return }
        hasRequestAtt = true
        attStartTime = Date()
        print("[ATT] calling Adjust.requestAppTrackingAuthorization (non-blocking)")
        Adjust.requestAppTrackingAuthorization { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                let status = ATTrackingManager.trackingAuthorizationStatus
                print("[ATT] callback → \(self.attStatusText(status))")
                self.attStatus = status
            }
        }
    }

    /// Suspends until the ATT dialog is dismissed (allow or deny).
    /// Call from a `.task {}` that runs after the UI is visible (e.g. AppCoordinator.start()).
    /// Subsequent calls return immediately — idempotent via `hasRequestAtt`.
    func requestAttAndWait() async {
        let currentStatus = ATTrackingManager.trackingAuthorizationStatus
        print("[ATT] requestAttAndWait — current=\(attStatusText(currentStatus)) hasRequestAtt=\(hasRequestAtt)")
        guard !hasRequestAtt else {
            print("[ATT] skipped — already requested")
            return
        }
        hasRequestAtt = true
        attStartTime = Date()
        print("[ATT] calling Adjust.requestAppTrackingAuthorization (awaitable)")

        await withCheckedContinuation { continuation in
            Adjust.requestAppTrackingAuthorization { [weak self] _ in
                guard let self else { continuation.resume(); return }
                Task { @MainActor in
                    let status = ATTrackingManager.trackingAuthorizationStatus
                    print("[ATT] callback → \(self.attStatusText(status))")
                    self.attStatus = status
                    continuation.resume()
                }
            }
        }
    }

    // MARK: - Internal

    /// Called by RevenueCatManager after RC is configured — pushes already-fetched Adjust ID to RC.
    func syncAdjustIdToRC() {
        guard Purchases.isConfigured, let id = adjustId, !id.isEmpty else { return }
        Purchases.shared.attribution.setAdjustID(id)
        print("[ATT] Adjust ID synced to RC (post-RC-init): \(id)")
    }

    private func getAdjustIdAndSync() {
        guard adjustSyncTask == nil else { return }
        adjustSyncTask = Task { [weak self] in
            guard let self else { return }
            if let id = await Adjust.adid(), !id.isEmpty {
                await MainActor.run {
                    if id != self.adjustId { self.adjustId = id }
                }
                if Purchases.isConfigured {
                    Purchases.shared.attribution.setAdjustID(id)
                    print("[ATT] Adjust ID synced to RC: \(id)")
                }
            }
        }
    }

    // MARK: - AdjustDelegate

    nonisolated func adjustAttributionChanged(_ attribution: ADJAttribution?) {
        Task { @MainActor in
            self.attribution = attribution
            self.getAdjustIdAndSync()
            DeeplinkHandler.shared.ingestAttribution(attribution)
        }
    }

    nonisolated func adjustDeferredDeeplinkReceived(_ deeplink: URL?) -> Bool {
        Task { @MainActor in
            DeeplinkHandler.shared.ingestDeferred(deeplink)
            self.isReady = true
        }
        return false
    }
}
