import SwiftUI

struct AppCoordinatorView: View {
    @State private var coordinator = AppCoordinator()
    let mainTabView: MainTabView

    var body: some View {
        Group {
            switch coordinator.stage {
            case .splash:
                SplashView()
            case .main:
                mainTabView
            }
        }
        .task {
            await coordinator.start()
        }
    }
}
