//
//  ExploreRepository.swift
//  IIP505
//

public protocol ExploreRepository: Sendable {
    func listContexts() async throws -> [ExploreContext]
    func listTopics(contextId: String, level: CEFRLevel?) async throws -> [ExploreTopic]
    func resetScenario(scenarioId: String) async throws
}
