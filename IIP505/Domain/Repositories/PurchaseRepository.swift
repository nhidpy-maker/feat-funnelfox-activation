import Foundation

/// Abstraction over a subscription / in-app purchase backend.
/// Domain layer is RevenueCat-agnostic.
public protocol PurchaseRepository: Sendable {

    func configure(apiKey: String) async
    func preloadAllPlacements() async

    /// Returns `true` if the entitlement `identifier` is currently active for this user.
    func isEntitlementActive(_ identifier: String) async -> Bool

    /// Purchases from the placement's offering. Returns whether the entitlement is now active. Throws on failure.
    func purchase(productID: String, placement: PaywallPlacement, entitlementIdentifier: String) async throws -> Bool

    /// Purchases from a specific offering by id. Returns whether the entitlement is now active. Throws on failure.
    func purchase(productID: String, offeringId: String, entitlementIdentifier: String) async throws -> Bool

    /// Restores past purchases and returns whether the entitlement is now active. Throws on failure.
    func restore(entitlementIdentifier: String) async throws -> Bool
}
