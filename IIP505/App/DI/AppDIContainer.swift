import Foundation

final class AppDIContainer {
    let apiClient: any APIClientProtocol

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
        let mainTab = MainTabView(
            homeView: makeHomeSceneDIContainer().makeHomeView(),
            exploreView: makeExporeSceneDIContainer().makeExporeView()
        )
        return AppCoordinatorView(mainTabView: mainTab)
    }
}
