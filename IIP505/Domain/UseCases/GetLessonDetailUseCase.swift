public nonisolated struct GetLessonDetailUseCase: UseCase {
    let repository: LessonRepository

    public init(repository: LessonRepository) {
        self.repository = repository
    }

    public func execute(_ input: String) async throws -> LessonDetail {
        try await repository.fetchLessonDetail(id: input)
    }
}
