//
//  LoginUseCase.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
public nonisolated struct LoginUseCase: UseCase {
    let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(_ input: Void) async throws -> AuthSession {
        try await repository.login()
    }
}
