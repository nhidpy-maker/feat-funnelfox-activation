//
//  ListExploreTopicsUseCase.swift
//  IIP505
//

public nonisolated struct ListExploreTopicsUseCase: UseCase {
    public struct Input: Sendable {
        public let contextId: String
        public let level: CEFRLevel?

        public init(contextId: String, level: CEFRLevel? = nil) {
            self.contextId = contextId
            self.level = level
        }
    }
    public typealias Output = [ExploreTopic]

    let repository: ExploreRepository

    public init(repository: ExploreRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws -> [ExploreTopic] {
        try await repository.listTopics(contextId: input.contextId, level: input.level)
    }
}
