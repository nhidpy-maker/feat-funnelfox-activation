//
//  QuizRepository.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

public protocol QuizRepository: Sendable {
    func fetchQuizList(conversationId: String) async throws -> [LessonQuestion]
    func fetchQuizDetail(conversationId: String, quizId: String) async throws -> LessonQuestion
    func evaluateQuiz(
        conversationId: String,
        quizId: String,
        answer: QuizAnswer
    ) async throws -> QuizEvaluation
}
