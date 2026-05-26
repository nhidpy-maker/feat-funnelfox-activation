//
//  GetCurrentUserUseCase.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

public nonisolated struct GetCurrentUserUseCase: UseCase {
    let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(_ input: Void) async throws -> User {
        try await repository.getCurrentUser()
    }
}
