public nonisolated struct GetLessonDetailUseCase: UseCase {

    public struct Input: Sendable {
        public let id: String
        public let source: ConversationSource

        public init(id: String, source: ConversationSource = .lp) {
            self.id = id
            self.source = source
        }
    }

    let repository: LessonRepository

    public init(repository: LessonRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws -> LessonDetail {
        try await repository.fetchLessonDetail(id: input.id, source: input.source)
    }
}
