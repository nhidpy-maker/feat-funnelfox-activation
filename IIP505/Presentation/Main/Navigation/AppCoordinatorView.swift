import FactoryKit
import SwiftUI

struct AppCoordinatorView: View {
    @State private var coordinator = Container.shared.appCoordinator()
    @State private var paywall = Container.shared.paywallCoordinator()
    @Injected(\.networkMonitor) private var networkMonitor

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
        // Global paywall presentation, hiển thị trên tất cả các route
        .fullScreenCover(item: Binding(
            get: { paywall.presentedPlacement },
            set: { if $0 == nil { paywall.dismiss() } }
        )) { placement in
            PaywallPresenter(placement: placement) { paywall.dismiss() }
        }
        .baseBottomSheet(
            isPresented: Binding(
                get: { !networkMonitor.isConnected },
                set: { _ in }
            ),
            showDragHandler: true
        ) {
            NoInternetSheetContent(onTryAgain: {})
        }
        .task { await coordinator.start() }
    }
}
