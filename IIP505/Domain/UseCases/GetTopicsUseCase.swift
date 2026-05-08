//
//  GetTopicsUseCase.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

public struct GetTopicsUseCase: UseCase {
    public struct Input: Sendable {
        public let category: String

        public init(category: String) {
            self.category = category
        }
    }
    public typealias Output = [Topic]

    let repository: TopicRepository

    public init(repository: TopicRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws -> Output {
        try await repository.fetchTopics(category: input.category)
    }
}
