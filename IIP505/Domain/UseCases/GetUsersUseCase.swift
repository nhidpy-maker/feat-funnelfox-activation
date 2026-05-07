import Foundation

public nonisolated struct GetUsersUseCase: UseCase {
    public typealias Input = Void
    public typealias Output = [User]

    private let repository: UserRepository

    public init(repository: UserRepository) {
        self.repository = repository
    }

    public func execute(_ input: Void) async throws -> [User] {
        try await repository.getUsers()
    }
}
