import Foundation

final class AppDIContainer {
    let apiClient: any APIClientProtocol

    init(baseURL: URL = URL(string: "https://dummyjson.com")!) {
        self.apiClient = APIClient(baseURL: baseURL)
    }

    func makeHomeSceneDIContainer() -> HomeSceneDIContainer {
        HomeSceneDIContainer(apiClient: apiClient)
    }

    func makeUsersSceneDIContainer() -> UsersSceneDIContainer {
        UsersSceneDIContainer(apiClient: apiClient)
    }

    func makeProductSceneDIContainer() -> ProductSceneDIContainer {
        ProductSceneDIContainer(apiClient: apiClient)
    }

    @MainActor
    func makeAppCoordinatorView() -> AppCoordinatorView {
        let mainTab = MainTabView(
            homeView: makeHomeSceneDIContainer().makeHomeView(),
            productView: makeProductSceneDIContainer().makeProductView(),
            usersView: makeUsersSceneDIContainer().makeUsersView()
        )
        return AppCoordinatorView(mainTabView: mainTab)
    }
}
