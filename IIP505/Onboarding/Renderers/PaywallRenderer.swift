// EnglishTutor/Onboarding/Renderers/PaywallRenderer.swift
import SwiftUI
import RevenueCat
import RevenueCatUI

/// Onboarding paywall — backed by RevenueCat's hosted Paywall UI.
///
/// The paywall is designed in the RevenueCat dashboard (Paywalls
/// editor) per offering. The `offeringId` from `PaywallSpec` selects
/// which offering's paywall renders. If the offering can't be fetched
/// (no network, bad ID, missing config) we fall back to the legacy
/// stub UI so the engine still advances.
struct PaywallRenderer: View {
    let spec: PaywallSpec
    let paywallId: String
    let flowId: String
    let analytics: OnboardingAnalytics
    let onAdvance: () -> Void

    @State private var offering: Offering?
    @State private var loadState: LoadState = .loading

    private enum LoadState: Equatable {
        case loading
        case ready
        case failed(String)
    }

    var body: some View {
        ZStack {
            switch loadState {
            case .loading:
                OnboardingBackground().ignoresSafeArea()
                ProgressView()
            case .ready:
                if let offering {
                    PaywallView(offering: offering)
                        .onPurchaseCompleted { _ in advance(purchased: true) }
                        .onRestoreCompleted { _ in advance(purchased: true) }
                        .onRequestedDismissal { advance(purchased: false) }
                } else {
                    fallbackStub
                }
            case .failed:
                fallbackStub
            }
        }
        .task {
            analytics.paywallShown(flowId: flowId, paywallId: paywallId,
                                   offeringId: spec.offeringId, isStub: false)
            await load()
        }
    }

    private func load() async {
        do {
            let offerings = try await Purchases.shared.offerings()
            // Prefer the offering whose identifier matches `spec.offeringId`;
            // fall back to the dashboard's "current" offering if not found.
            let pick = offerings.offering(identifier: spec.offeringId) ?? offerings.current
            await MainActor.run {
                self.offering = pick
                self.loadState = .ready
            }
        } catch {
            await MainActor.run {
                self.loadState = .failed("\(error)")
            }
        }
    }

    private func advance(purchased: Bool) {
        analytics.paywallDismissed(flowId: flowId, paywallId: paywallId,
                                   hadPurchase: purchased)
        onAdvance()
    }

    /// Minimal fallback so the flow keeps progressing if RevenueCat is
    /// misconfigured or offline. No purchase logic — just a skip button.
    private var fallbackStub: some View {
        ZStack {
            OnboardingBackground().ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text("Paywall unavailable")
                    .font(AppTheme.Font.display(22, .bold))
                    .foregroundStyle(.black)
                Text("Could not load offering '\(spec.offeringId)'.")
                    .font(AppTheme.Font.body(13))
                    .foregroundStyle(OnboardingPalette.bodyMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Spacer()
                OnboardingCTAButton("Continue") {
                    advance(purchased: false)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }

    /// Test hook kept for parity with the previous renderer. The
    /// analytics event also fires from `.task` so existing tests
    /// don't need to drive `onAppear` separately.
    func onAppearForTest() {
        analytics.paywallShown(flowId: flowId, paywallId: paywallId,
                               offeringId: spec.offeringId, isStub: false)
    }
}
