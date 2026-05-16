import FactoryKit
import SwiftUI

struct AppCoordinatorView: View {
    @State private var coordinator = Container.shared.appCoordinator()

    var body: some View {
        @Bindable var bindable = coordinator

        Group {
            switch coordinator.stage {
            case .splash:
                SplashView()
            // case .onboarding:
            //     onboardingView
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
        .task { await coordinator.start() }
    }

    private func modalDestination(for modal: AppModal) -> AnyView {
        switch modal {
        case .paywall:
            return AnyView(Text("Paywall"))
        case .paywallLastChance:
            return AnyView(Text("PaywallLastChance"))

        }
    }
}
