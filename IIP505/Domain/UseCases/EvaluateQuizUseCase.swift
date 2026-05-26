//
//  EvaluateQuizUseCase.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

public nonisolated struct EvaluateQuizUseCase: UseCase {

    public struct Input: Sendable, Hashable {
        public let conversationId: String
        public let quizId: String
        public let answer: QuizAnswer

        public init(conversationId: String, quizId: String, answer: QuizAnswer) {
            self.conversationId = conversationId
            self.quizId = quizId
            self.answer = answer
        }
    }

    let repository: QuizRepository

    public init(repository: QuizRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws -> QuizEvaluation {
        try await repository.evaluateQuiz(
            conversationId: input.conversationId,
            quizId: input.quizId,
            answer: input.answer
        )
    }
}
