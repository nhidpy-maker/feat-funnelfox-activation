import Foundation

final class AppDIContainer {
    let apiClient: any APIClientProtocol

    init(baseURL: URL = URL(string: "https://dummyjson.com")!) {
        self.apiClient = APIClient(baseURL: baseURL)
    }

    func makeUsersSceneDIContainer() -> UsersSceneDIContainer {
        UsersSceneDIContainer(apiClient: apiClient)
    }

    func makeProductSceneDIContainer() -> ProductSceneDIContainer {
        ProductSceneDIContainer(apiClient: apiClient)
    }
}
