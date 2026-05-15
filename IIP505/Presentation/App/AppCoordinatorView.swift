import SwiftUI

struct AppCoordinatorView: View {
    @State private var coordinator: AppCoordinator
    let mainTabView: MainTabView
    // let onboardingView: OnboardingCoordinatorView   // TODO: enable with onboarding module
    let modalDestination: (AppModal) -> AnyView

    init(
        coordinator: AppCoordinator,
        mainTabView: MainTabView,
        // onboardingView: OnboardingCoordinatorView,
        modalDestination: @escaping (AppModal) -> AnyView
    ) {
        _coordinator = State(initialValue: coordinator)
        self.mainTabView = mainTabView
        // self.onboardingView = onboardingView
        self.modalDestination = modalDestination
    }

    var body: some View {
        @Bindable var bindable = coordinator

        Group {
            switch coordinator.stage {
            case .splash:
                SplashView()
            // case .onboarding:
            //     onboardingView
            case .main:
                mainTabView
            }
        }
        .environment(coordinator)
        .sheet(item: $bindable.sheet) { modalDestination($0) }
        .fullScreenCover(item: $bindable.cover) { modalDestination($0) }
        .task { await coordinator.start() }
    }
}
