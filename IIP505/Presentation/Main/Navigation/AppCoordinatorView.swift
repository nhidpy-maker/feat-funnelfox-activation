import FactoryKit
import SwiftUI

struct AppCoordinatorView: View {
    @State private var coordinator = Container.shared.appCoordinator()
    @State private var paywall = Container.shared.paywallGate()

    var body: some View {
        Group {
            switch coordinator.stage {
            case .splash:
                SplashView()
            case .onboarding:
                OnboardingRoot(legacyProfile: coordinator.onboardingProfile)
                    .onChange(of: coordinator.onboardingProfile.onboarded) { _, done in
                        if done { coordinator.finishOnboarding() }
                    }
            case .main:
                MainTabView()
            }
        }
        .environment(coordinator)
        // Global paywall presentation
        .fullScreenCover(item: Binding(
            get: { paywall.presentedPlacement },
            set: { if $0 == nil { paywall.dismiss() } }
        )) { placement in
            PaywallPresenter(placement: placement) { paywall.dismiss() }
        }
        // FunnelFox activation
        .fullScreenCover(item: Binding(
            get: { coordinator.activationModal },
            set: { if $0 == nil { coordinator.dismissActivation() } }
        )) { ctx in
            let vm = Container.shared.activationViewModel(ctx.prefillEmail)
            vm.onSuccess = { coordinator.handleActivationSuccess() }
            vm.onSkip = { coordinator.dismissActivation() }
            return ActivationView(viewModel: vm)
        }
        // Observe live deeplink intent (app đang chạy)
        .onChange(of: DeeplinkHandler.shared.pendingIntent) { _, intent in
            guard let intent else { return }
            if case .funnelfoxActivation(let email) = intent {
                coordinator.presentActivation(email: email)
                DeeplinkHandler.shared.clearIntent()
            }
        }
        .task { await coordinator.start() }
    }
}
