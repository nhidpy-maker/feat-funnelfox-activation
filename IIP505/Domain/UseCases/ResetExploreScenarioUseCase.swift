//
//  ResetExploreScenarioUseCase.swift
//  IIP505
//

public nonisolated struct ResetExploreScenarioUseCase: UseCase {
    public typealias Input = String   // scenarioId
    public typealias Output = Void

    let repository: ExploreRepository

    public init(repository: ExploreRepository) {
        self.repository = repository
    }

    public func execute(_ input: String) async throws {
        try await repository.resetScenario(scenarioId: input)
    }
}
