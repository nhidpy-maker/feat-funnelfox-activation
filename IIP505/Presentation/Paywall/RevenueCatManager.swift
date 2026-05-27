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
public final class RevenueCatManager {

    public static let shared = RevenueCatManager()

    private let _repo: RevenueCatPurchaseRepository

    /// Entitlement identifier to check for premium status. Override before calling `configure`.
    public var entitlementIdentifier: String = "premium"

    /// `true` when the user has at least one active entitlement.
    /// Updated automatically by `configure` and `fetchUserInfo`.
    public private(set) var isPremium: Bool = false

    private init() {
        _repo = RevenueCatPurchaseRepository()
    }

    // MARK: - Public API

    /// Configure the SDK, fetch subscription status, and preload all placements concurrently.
    /// Call once at app launch — safe to `await` from `App.init` or `applicationDidFinishLaunching`.
    public func configure(apiKey: String) async {
        let bundleId = Bundle.main.bundleIdentifier ?? "unknown"
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        print("[Paywall] configure — SDK init started")
        print("[Paywall] configure — app bundleId=\(bundleId), version=\(appVersion) (\(build))")
        print("[Paywall] configure — apiKey=\(String(apiKey.prefix(12)))…")
        await _repo.configure(apiKey: apiKey)
        let sdkVersion = Purchases.frameworkVersion
        let rcAppUserId = await (try? Purchases.shared.customerInfo())?.originalAppUserId ?? "unknown"
        print("[Paywall] configure — RC SDK version=\(sdkVersion)")
        print("[Paywall] configure — RC originalAppUserId=\(rcAppUserId)")
        async let user: Bool = fetchUserInfo()
        async let preload: Void = _repo.preloadAllPlacements()
        _ = await (user, preload)
        print("[Paywall] configure — done, isPremium=\(self.isPremium)")
    }

    /// Fetches current entitlement status and updates `isPremium`. Returns the new value.
    @discardableResult
    public func fetchUserInfo() async -> Bool {
        guard let info = try? await Purchases.shared.customerInfo() else {
            print("[Paywall] fetchUserInfo — failed to fetch customerInfo")
            isPremium = false
            return false
        }
        let allEntitlements = info.entitlements.all
        print("[Paywall] fetchUserInfo — entitlements count=\(allEntitlements.count)")
        allEntitlements.forEach { id, e in
            print("[Paywall] fetchUserInfo — entitlement id=\(id), isActive=\(e.isActive), product=\(e.productIdentifier), expiration=\(e.expirationDate?.description ?? "nil")")
        }
        isPremium = info.entitlements[entitlementIdentifier]?.isActive == true
        print("[Paywall] fetchUserInfo — checking '\(entitlementIdentifier)' → isPremium=\(isPremium)")
        return isPremium
    }

    /// Preloads offerings cache and refreshes user info concurrently for a placement.
    public func fetchPlacement(_ placement: PaywallPlacement) async {
        print("[Paywall] fetchPlacement — \(placement.identifier)")
        async let preload: Void = _repo.preloadAllPlacements()
        async let user: Bool = fetchUserInfo()
        _ = await (preload, user)
        print("[Paywall] fetchPlacement — done, isPremium=\(isPremium)")
    }

    // MARK: - Purchase / Restore

    /// Purchases by placement (primary path — RC offering resolved via placement).
    @discardableResult
    public func purchase(productID: String, placement: PaywallPlacement) async -> Bool {
        do {
            try await _repo.purchase(productID: productID, placement: placement)
            return await fetchUserInfo()
        } catch {
            // TODO: open paywall for `placement` as fallback
            return false
        }
    }

    /// Purchases by offeringId (default paywall path — used when no placement offering is configured).
    @discardableResult
    public func purchase(productID: String, offeringId: String) async -> Bool {
        do {
            try await _repo.purchase(productID: productID, offeringId: offeringId)
            return await fetchUserInfo()
        } catch {
            // TODO: open paywall fallback
            return false
        }
    }

    /// Restores past purchases. On error opens the paywall as fallback (if placement provided).
    @discardableResult
    public func restore(fallbackPlacement: PaywallPlacement? = nil) async -> Bool {
        do {
            try await _repo.restore()
            return await fetchUserInfo()
        } catch {
            // TODO: open paywall for `fallbackPlacement` as fallback (if provided)
            return false
        }
    }

    // MARK: - Internal (used by PaywallPresenter)

    internal func offering(byId offeringId: String) async -> Offering? {
        print("[Paywall] paywallOffering — fetching by offeringId=\(offeringId)")
        let offering = await _repo.offering(byId: offeringId)
        if let offering {
            print("[Paywall] paywallOffering — found offering=\(offering.identifier)")
        } else {
            print("[Paywall] paywallOffering — nil for offeringId=\(offeringId)")
        }
        return offering
    }

    internal func paywallOffering(for placement: PaywallPlacement) async -> Offering? {
        print("[Paywall] paywallOffering — fetching for placement=\(placement.identifier)")
        let offering = await _repo.paywallOffering(for: placement)
        if let offering {
            print("[Paywall] paywallOffering — found offering=\(offering.identifier)")
        } else {
            print("[Paywall] paywallOffering — nil for placement=\(placement.identifier) (not configured or products unavailable)")
        }
        return offering
    }

    /// Refreshes premium status then fires the callback on the main actor.
    internal func notifyDismiss(
        placement: PaywallPlacement,
        onDismiss: @escaping (_ isPremium: Bool, _ placement: PaywallPlacement) -> Void
    ) {
        print("[Paywall] dismissed — placement=\(placement.identifier), refreshing status")
        Task {
            let premium = await fetchUserInfo()
            print("[Paywall] notifyDismiss — isPremium=\(premium)")
            onDismiss(premium, placement)
        }
    }
}
