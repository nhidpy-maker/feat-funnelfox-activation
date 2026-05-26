//
//  GetWeeklyTargetUseCase.swift
//  IIP505
//
//  Created by Dux Nham on 25/5/26.
//

public nonisolated struct GetWeeklyTargetUseCase: UseCase {
    let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(_ input: Void) async throws -> WeeklyTarget {
        try await repository.getWeeklyTarget()
    }
}
