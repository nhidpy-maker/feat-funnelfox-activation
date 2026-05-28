//
//  ExploreRepositoryImpl.swift
//  IIP505
//

import AperoServiceKitSwift

nonisolated struct ExploreRepositoryImpl: ExploreRepository {
    private let sdk: ApeClient

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func listContexts() async throws -> [ExploreContext] {
        let dtos = try await sdk.explore.listContexts()
        return dtos.map(ExploreMapper.toDomain)
    }

    func listTopics(contextId: String, level: CEFRLevel?) async throws -> [ExploreTopic] {
        let sdkLevel = level.flatMap { AperoServiceKitSwift.CEFRLevel(rawValue: $0.rawValue) }
        let dtos = try await sdk.explore.listTopics(contextId: contextId, level: sdkLevel)
        return dtos.map(ExploreMapper.toDomain)
    }

    func resetScenario(scenarioId: String) async throws {
        _ = try await sdk.explore.resetScenario(scenarioId: scenarioId)
    }
}
