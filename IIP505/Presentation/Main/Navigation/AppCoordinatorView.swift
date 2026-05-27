import FactoryKit
import SwiftUI

struct AppCoordinatorView: View {
    @State private var coordinator = Container.shared.appCoordinator()
    @Injected(\.networkMonitor) private var networkMonitor

    var body: some View {
        @Bindable var bindable = coordinator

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
        .sheet(item: $bindable.sheet) { modal in
            modalDestination(for: modal)
        }
        .fullScreenCover(item: $bindable.cover) { modal in
            modalDestination(for: modal)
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

    private func modalDestination(for modal: AppModal) -> AnyView {
        switch modal {
        case .paywall(let placement):
            return AnyView(
                PaywallPresenter(placement: placement) {
                    coordinator.dismiss()
                }
            )
        }
    }
}
