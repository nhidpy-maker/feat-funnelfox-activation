//
//  GetQuizDetailUseCase.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

public nonisolated struct GetQuizDetailUseCase: UseCase {

    public struct Input: Sendable, Hashable {
        public let conversationId: String
        public let quizId: String

        public init(conversationId: String, quizId: String) {
            self.conversationId = conversationId
            self.quizId = quizId
        }
    }

    let repository: QuizRepository

    public init(repository: QuizRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws -> LessonQuestion {
        try await repository.fetchQuizDetail(
            conversationId: input.conversationId,
            quizId: input.quizId
        )
    }
}
