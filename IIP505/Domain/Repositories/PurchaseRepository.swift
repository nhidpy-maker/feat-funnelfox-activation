import Foundation

/// Abstraction over a subscription / in-app purchase backend.
/// Domain layer is RevenueCat-agnostic.
public protocol PurchaseRepository: Sendable {

    func configure(apiKey: String) async
    func preloadAllPlacements() async

    /// Returns `true` if the entitlement `identifier` is currently active for this user.
    func isEntitlementActive(_ identifier: String) async -> Bool

    /// Purchases from the placement's offering. Throws on failure or user cancellation.
    func purchase(productID: String, placement: PaywallPlacement) async throws

    /// Purchases from a specific offering by id. Used by the default paywall fallback.
    func purchase(productID: String, offeringId: String) async throws

    /// Restores past purchases. Throws on failure.
    func restore() async throws
}
