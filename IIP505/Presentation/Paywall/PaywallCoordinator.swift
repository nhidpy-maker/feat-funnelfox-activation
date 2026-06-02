import Foundation

/// Owns the app's single global paywall modal.
///
/// This is deliberately **separate** from the stack `Router` (push/pop): a paywall is a
/// full-screen modal that must appear above *all* navigation contexts — onboarding plus the
/// three independent tab stacks — so it can't live on any one `NavigationStack`.
///
/// Usage from any view (one shared instance, resolved via DI):
/// ```swift
/// @Injected(\.paywallCoordinator) private var paywall
/// // ...
/// paywall.show(.lessonHomeClick) { isPremium, _ in
///     if isPremium { /* unlock the lesson */ }
/// }
/// ```
/// The presentation site is declared **once** in `AppCoordinatorView` as a `.fullScreenCover`
/// bound to `presentedPlacement`. Feature views never declare their own paywall cover.
@MainActor
@Observable
final class PaywallCoordinator {

    /// Non-nil while a paywall is on screen. Drives the app-root `.fullScreenCover`.
    private(set) var presentedPlacement: PaywallPlacement?

    /// The caller's completion, fired exactly once when the paywall closes.
    private var onComplete: ((_ isPremium: Bool, _ placement: PaywallPlacement) -> Void)?

    /// Shows the paywall for `placement`. If the user is already premium this no-ops and
    /// reports `isPremium: true` immediately, so call sites can gate without a separate check.
    /// - Parameter onComplete: called once when the paywall closes, after premium status is refreshed.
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

    /// Closes the paywall. Idempotent — safe to call from both the cover's dismiss binding and
    /// the presenter's `onDismiss`. Refreshes premium status, then fires the caller's completion.
    func dismiss() {
        guard let placement = presentedPlacement else { return }
        presentedPlacement = nil
        let completion = onComplete
        onComplete = nil
        RevenueCatManager.shared.notifyDismiss(placement: placement) { isPremium, placement in
            completion?(isPremium, placement)
        }
    }

    /// Convenience: restore purchases and dismiss on success.
    @discardableResult
    func restore() async -> Bool {
        let isActive = await RevenueCatManager.shared.restore()
        if isActive { dismiss() }
        return isActive
    }
}
