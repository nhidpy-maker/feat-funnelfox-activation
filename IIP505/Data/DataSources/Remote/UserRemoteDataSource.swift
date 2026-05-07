import Foundation

protocol UserRemoteDataSource: Sendable {
    func fetchUsers() async throws -> [UserDTO]
}

nonisolated struct UserRemoteDataSourceImpl: UserRemoteDataSource {
    private let apiClient: any APIClientProtocol

    init(apiClient: any APIClientProtocol) {
        self.apiClient = apiClient
    }

    func fetchUsers() async throws -> [UserDTO] {
        let endpoint = APIEndpoint(path: "users", method: .get)
        return try await apiClient.request(endpoint)
    }
}
