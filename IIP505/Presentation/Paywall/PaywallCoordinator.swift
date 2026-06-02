import Foundation

/// Ví dụ sử dụng:
/// ```swift
/// @Injected(\.paywallCoordinator) private var paywall
/// // ...
/// paywall.show(.lessonHomeClick) { isPremium, _ in
///     if isPremium { /* unlock the lesson */ }
/// }
/// ```
@MainActor
@Observable
final class PaywallCoordinator {
    private(set) var presentedPlacement: PaywallPlacement?

    private var onComplete: ((_ isPremium: Bool, _ placement: PaywallPlacement) -> Void)?

    func show(
        _ placement: PaywallPlacement,
        onComplete: ((_ isPremium: Bool, _ placement: PaywallPlacement) -> Void)? = nil
    ) {
        guard !RevenueCatManager.shared.isPremium else {
            onComplete?(true, placement)
            return
        }
        self.onComplete = onComplete
        presentedPlacement = placement
    }

    func dismiss() {
        guard let placement = presentedPlacement else { return }
        presentedPlacement = nil
        let completion = onComplete
        onComplete = nil
        RevenueCatManager.shared.notifyDismiss(placement: placement) { isPremium, placement in
            completion?(isPremium, placement)
        }
    }

    @discardableResult
    func restore() async -> Bool {
        let isActive = await RevenueCatManager.shared.restore()
        if isActive { dismiss() }
        return isActive
    }
}
