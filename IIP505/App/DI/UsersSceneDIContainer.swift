import Foundation
import SwiftUI

final class UsersSceneDIContainer {
    private let apiClient: any APIClientProtocol

    init(apiClient: any APIClientProtocol) {
        self.apiClient = apiClient
    }

    private func makeUserRemoteDataSource() -> any UserRemoteDataSource {
        UserRemoteDataSourceImpl(apiClient: apiClient)
    }

    private func makeUserRepository() -> any UserRepository {
        UserRepositoryImpl(remoteDataSource: makeUserRemoteDataSource())
    }

    private func makeGetUsersUseCase() -> GetUsersUseCase {
        GetUsersUseCase(repository: makeUserRepository())
    }

    private func makeUsersViewModel() -> UsersViewModel {
        UsersViewModel(getUsersUseCase: makeGetUsersUseCase())
    }

    func makeUsersView() -> UsersView {
        UsersView(viewModel: makeUsersViewModel())
    }
}
