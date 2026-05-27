import Combine
import Foundation
import SwiftUI

/// Lightweight coordinator for imperative paywall presentation flows (UIKit bridges,
/// programmatic navigation, deep links, etc.).
///
/// For pure-SwiftUI call sites, prefer `AppCoordinator.present(_:as:onDismiss:)` instead.
@MainActor
public final class PaywallCoordinator: ObservableObject {

    @Published public var presentedPlacement: PaywallPlacement?

    private let repository: PurchaseRepository

    public init(repository: PurchaseRepository) {
        self.repository = repository
    }

    /// Triggers presentation for a placement. The owning view should observe
    /// `presentedPlacement` and present `PaywallPresenter` when non-nil.
    public func present(_ placement: PaywallPlacement) {
        presentedPlacement = placement
    }

    public func dismiss() {
        presentedPlacement = nil
    }

    /// Convenience: restore purchases, dismiss on success, and return whether premium is active.
    @discardableResult
    public func restore() async -> Bool {
        try? await repository.restore()
        let isActive = await repository.isEntitlementActive("premium")
        if isActive { dismiss() }
        return isActive
    }
}
