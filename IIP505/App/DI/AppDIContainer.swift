import Foundation

final class AppDIContainer {
    let apiClient: any APIClientProtocol
    
    let toastManager = ToastManager()

    init(baseURL: URL = URL(string: "https://dummyjson.com")!) {
        self.apiClient = APIClient(baseURL: baseURL)
    }

    func makeHomeSceneDIContainer() -> HomeSceneDIContainer {
        HomeSceneDIContainer(apiClient: apiClient)
    }

    func makeProductSceneDIContainer() -> ProductSceneDIContainer {
        ProductSceneDIContainer(apiClient: apiClient)
    }

    func makeExporeSceneDIContainer() -> ExporeSceneDIContainer {
        ExporeSceneDIContainer(apiClient: apiClient)
    }

    @MainActor
    func makeAppCoordinatorView() -> AppCoordinatorView {
        let exploreContainer = makeExporeSceneDIContainer()
        let mainTab = MainTabView(
            homeView: makeHomeSceneDIContainer().makeHomeView(),
            exploreView: exploreContainer.makeExporeView(),
            exploreDestination: { route in
                exploreContainer.destination(for: route)
            }
        )
        return AppCoordinatorView(mainTabView: mainTab)
    }
}
