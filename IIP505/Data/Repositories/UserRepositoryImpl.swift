import Foundation

nonisolated struct UserRepositoryImpl: UserRepository {
    private let remoteDataSource: any UserRemoteDataSource

    init(remoteDataSource: any UserRemoteDataSource) {
        self.remoteDataSource = remoteDataSource
    }

    func getUsers() async throws -> [User] {
        let dtos = try await remoteDataSource.fetchUsers()
        return dtos.map { $0.toDomain() }
    }
}
