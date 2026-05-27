import Foundation
import RevenueCat

/// RevenueCat-backed implementation of `PurchaseRepository`.
/// Actor isolation replaces manual locking; the RC SDK handles its own offering cache.
public actor RevenueCatPurchaseRepository: PurchaseRepository {

    public init() {}

    // MARK: - Configuration

    public func configure(apiKey: String) async {
        Purchases.configure(withAPIKey: apiKey)
    }

    // MARK: - Offerings

    /// Warms the RC SDK's internal offering cache in one network round-trip.
    /// Subsequent `paywallOffering(for:)` calls return instantly from the SDK cache.
    public func preloadAllPlacements() async {
        do {
            print("[Paywall] preloadAllPlacements — start")
            _ = try await Purchases.shared.offerings()
        } catch {
            print("[Paywall] preloadAllPlacements — error: \(error)")
        }
    }

    /// Returns the offering for a placement. Falls back to a live fetch on cache miss.
    /// Used directly by `RevenueCatManager` — not part of the Domain protocol since
    /// `Offering` is an RC SDK type.
    public func paywallOffering(for placement: PaywallPlacement) async -> Offering? {
        do {
            let offerings = try await Purchases.shared.offerings()
            print("[Paywall] repo — offerings fetched count=\(offerings.all.count), keys=[\(offerings.all.keys.joined(separator: ", "))]")
            let offering = offerings.currentOffering(forPlacement: placement.identifier) ?? offerings.current
            print("[Paywall] repo — resolved offering=\(offering?.identifier ?? "nil") for placement=\(placement.identifier)")
            return offering
        } catch {
            print("[Paywall] repo — paywallOffering error: \(error)")
            return nil
        }
    }

    /// Returns the offering matching `offeringId` directly from the offerings map.
    public func offering(byId offeringId: String) async -> Offering? {
        do {
            let offerings = try await Purchases.shared.offerings()
            print("[Paywall] all offerings loaded: \(offerings.all.keys.joined(separator: ", "))")
            return offerings.all[offeringId]
        } catch {
            print("[Paywall] offering(byId=\(offeringId)) — error: \(error)")
            return nil
        }
    }

    // MARK: - Entitlements

    public func isEntitlementActive(_ identifier: String) async -> Bool {
        guard let info = try? await Purchases.shared.customerInfo() else { return false }
        return info.entitlements[identifier]?.isActive == true
    }

    // MARK: - Purchase / Restore

    public func purchase(productID: String, placement: PaywallPlacement, entitlementIdentifier: String) async throws -> Bool {
        let offerings = try await Purchases.shared.offerings()
        let package = offerings
            .currentOffering(forPlacement: placement.identifier)?
            .availablePackages
            .first { $0.storeProduct.productIdentifier == productID }
        guard let package else { throw PurchaseError.unavailable }
        return try await makePurchase(package: package, entitlementIdentifier: entitlementIdentifier)
    }

    public func purchase(productID: String, offeringId: String, entitlementIdentifier: String) async throws -> Bool {
        let offerings = try await Purchases.shared.offerings()
        let package = offerings.all[offeringId]?
            .availablePackages
            .first { $0.storeProduct.productIdentifier == productID }
        guard let package else { throw PurchaseError.unavailable }
        return try await makePurchase(package: package, entitlementIdentifier: entitlementIdentifier)
    }

    private func makePurchase(package: Package, entitlementIdentifier: String) async throws -> Bool {
        let result = try await Purchases.shared.purchase(package: package)
        if result.userCancelled { throw PurchaseError.userCancelled }
        return result.customerInfo.entitlements[entitlementIdentifier]?.isActive == true
    }

    public func restore(entitlementIdentifier: String) async throws -> Bool {
        let info = try await Purchases.shared.restorePurchases()
        return info.entitlements[entitlementIdentifier]?.isActive == true
    }
}

public enum PurchaseError: Error, Equatable {
    case userCancelled
    case network
    case unavailable
    case alreadyOwnedByAnotherAccount
    case unknown(String)
}
