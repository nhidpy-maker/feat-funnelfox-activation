//
//  ListExploreContextsUseCase.swift
//  IIP505
//

public nonisolated struct ListExploreContextsUseCase: UseCase {
    public typealias Input = Void
    public typealias Output = [ExploreContext]

    let repository: ExploreRepository

    public init(repository: ExploreRepository) {
        self.repository = repository
    }

    public func execute(_ input: Void) async throws -> [ExploreContext] {
        try await repository.listContexts()
    }
}
