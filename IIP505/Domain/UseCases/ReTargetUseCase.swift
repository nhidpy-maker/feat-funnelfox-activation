//
//  ReTargetUseCase.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

public nonisolated struct ReTargetUseCase: UseCase {
    public struct Input: Sendable {
        public let specificTarget: String?
        public let targetCEFR: String?
        public let deadlineWeeks: Int?
        public let user: User
    }

    public typealias Output = Void

    let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws {
        try await repository.reTarget(
            specificTarget: input.specificTarget,
            targetCEFR:     input.targetCEFR,
            deadlineWeeks:  input.deadlineWeeks,
            user:           input.user
        )
    }
}
