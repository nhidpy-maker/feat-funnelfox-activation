//
//  GetQuizListUseCase.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

public nonisolated struct GetQuizListUseCase: UseCase {
    let repository: QuizRepository

    public init(repository: QuizRepository) {
        self.repository = repository
    }

    public func execute(_ input: String) async throws -> [LessonQuestion] {
        try await repository.fetchQuizList(conversationId: input)
    }
}
