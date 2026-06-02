import Foundation
import RevenueCat

/// Single entry point for all RevenueCat functionality.
///
/// Typical usage:
/// ```swift
/// // App launch
/// await RevenueCatManager.shared.configure(apiKey: "appl_...")
///
/// // Check premium anywhere (synchronous, no await)
/// if RevenueCatManager.shared.isPremium { ... }
/// ```
@Observable
@MainActor
final class RevenueCatManager {

    static let shared = RevenueCatManager()

    private let _repo: RevenueCatPurchaseRepository

    /// Entitlement identifier to check for premium status. Override before calling `configure`.
    private var entitlementIdentifier: String = "pro"

    public private(set) var isPremium: Bool = false

    weak var toastManager: ToastManager?

    private init() {
        _repo = RevenueCatPurchaseRepository()
    }

    // MARK: - Public API

    /// Configure the SDK, fetch subscription status, and preload all placements concurrently.
    /// Call once at app launch — safe to `await` from `App.init` or `applicationDidFinishLaunching`.
    func configure(apiKey: String, entitlementIdentifier: String = "pro") async {
        self.entitlementIdentifier = entitlementIdentifier
        let bundleId = Bundle.main.bundleIdentifier ?? "unknown"
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        print("[Paywall] configure — SDK init started")
        print("[Paywall] configure — app bundleId=\(bundleId), version=\(appVersion) (\(build))")
        print("[Paywall] configure — apiKey=\(String(apiKey.prefix(12)))…")
        Purchases.logLevel = .debug
        await _repo.configure(apiKey: apiKey)
        AdjustManager.shared.syncAdjustIdToRC()
        let sdkVersion = Purchases.frameworkVersion
        print("[Paywall] configure — RC SDK version=\(sdkVersion)")
        async let user: Void = fetchUserInfo()
        async let preload: Void = _repo.preloadAllPlacements()
        _ = await (user, preload)
        print("[Paywall] configure — done, isPremium=\(self.isPremium)")
    }

    private func fetchUserInfo() async {
        guard let info = try? await Purchases.shared.customerInfo() else {
            print("[Paywall] fetchUserInfo — failed to fetch customerInfo")
            // isPremium = false
            return
        }
        let allEntitlements = info.entitlements.all
        print("[Paywall] fetchUserInfo — entitlements count=\(allEntitlements.count)")
        allEntitlements.forEach { id, e in
            print("[Paywall] fetchUserInfo — entitlement id=\(id), isActive=\(e.isActive), product=\(e.productIdentifier), expiration=\(e.expirationDate?.description ?? "nil")")
        }
        //: duypd — uncomment to restore real entitlement check
        isPremium = info.entitlements[entitlementIdentifier]?.isActive == true
        print("[Paywall] fetchUserInfo — checking '\(entitlementIdentifier)' → isPremium=\(isPremium)")
    }

    /// Preloads offerings cache and refreshes user info concurrently for a placement.
    func fetchPlacement(_ placement: PaywallPlacement) async {
        print("[Paywall] fetchPlacement — \(placement.id)")
        async let preload: Void = _repo.preloadAllPlacements()
        async let user: Void = fetchUserInfo()
        _ = await (preload, user)
        print("[Paywall] fetchPlacement — done, isPremium=\(isPremium)")
    }

    // MARK: - Purchase / Restore

    /// Purchases by placement (primary path — RC offering resolved via placement).
    func purchase(productID: String, placement: PaywallPlacement) async {
        do {
            isPremium = try await _repo.purchase(productID: productID, placement: placement, entitlementIdentifier: entitlementIdentifier)
        } catch {
            toastManager?.show(purchaseErrorMessage(error), type: .error)
        }
    }

    /// Purchases by offeringId (default paywall path — used when no placement offering is configured).
    func purchase(productID: String, offeringId: String) async {
        do {
            isPremium = try await _repo.purchase(productID: productID, offeringId: offeringId, entitlementIdentifier: entitlementIdentifier)
        } catch {
            toastManager?.show(purchaseErrorMessage(error), type: .error)
        }
    }

    /// Restores past purchases. Uses the CustomerInfo returned by RC directly — no second API call.
    func restore(fallbackPlacement: PaywallPlacement? = nil) async {
        do {
            isPremium = try await _repo.restore(entitlementIdentifier: entitlementIdentifier)
        } catch {
            toastManager?.show(purchaseErrorMessage(error), type: .error)
        }
    }

    private func purchaseErrorMessage(_ error: Error) -> String {
        switch error {
        case PurchaseError.userCancelled:   return ""
        case PurchaseError.unavailable:     return "This product is currently unavailable. Please try again later."
        case PurchaseError.network:         return "Purchase failed due to a network issue. Please check your connection."
        case PurchaseError.alreadyOwnedByAnotherAccount: return "This subscription is already linked to another account."
        default:                            return "Something went wrong. Please try again."
        }
    }

    // MARK: - Internal (used by PaywallPresenter)

    internal func offering(byId offeringId: String) async -> Offering? {
        print("[Paywall] paywallOffering — fetching by offeringId=\(offeringId)")
        let offering = await _repo.offering(byId: offeringId)
        if let offering {
            print("[Paywall] paywallOffering — found offering=\(offering)")
        } else {
            print("[Paywall] paywallOffering — nil for offeringId=\(offeringId)")
        }
        return offering
    }

    internal func paywallOffering(for placement: PaywallPlacement) async -> Offering? {
        print("[Paywall] paywallOffering — fetching for placement=\(placement.id)")
        let offering = await _repo.paywallOffering(for: placement)
        if let offering {
            print("[Paywall] paywallOffering — found offering=\(offering.identifier)")
        } else {
            print("[Paywall] paywallOffering — nil for placement=\(placement.id) (not configured or products unavailable)")
        }
        return offering
    }

    /// Refreshes premium status then fires the callback on the main actor.
    internal func notifyDismiss(
        placement: PaywallPlacement,
        onDismiss: @escaping (_ isPremium: Bool, _ placement: PaywallPlacement) -> Void
    ) {
        print("[Paywall] dismissed — placement=\(placement.id), refreshing status")
        Task {
            await fetchUserInfo()
            print("[Paywall] notifyDismiss — isPremium=\(isPremium)")
            onDismiss(isPremium, placement)
        }
    }
}
