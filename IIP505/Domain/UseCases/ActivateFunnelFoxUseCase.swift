public nonisolated struct ActivateFunnelFoxUseCase: UseCase {
    public struct Input: Sendable {
        public let email: String
        public init(email: String) { self.email = email }
    }
    public typealias Output = Void

    let repository: ActivationRepository

    public init(repository: ActivationRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws {
        try await repository.activateWithEmail(input.email)
    }
}
