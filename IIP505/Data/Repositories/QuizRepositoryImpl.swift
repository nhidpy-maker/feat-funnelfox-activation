//
//  QuizRepositoryImpl.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated struct QuizRepositoryImpl: QuizRepository {

    private let sdk: ApeClient

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func fetchQuizList(conversationId: String) async throws -> [LessonQuestion] {
        let dtos = try await sdk.learning.quizList(conversationId: conversationId)
        return dtos.map(QuizMapper.questionToDomain)
    }

    func fetchQuizDetail(conversationId: String, quizId: String) async throws -> LessonQuestion {
        let dto = try await sdk.learning.quizDetail(conversationId: conversationId, quizId: quizId)
        return QuizMapper.questionToDomain(dto)
    }

    func evaluateQuiz(
        conversationId: String,
        quizId: String,
        answer: QuizAnswer
    ) async throws -> QuizEvaluation {
        let request = QuizEvalRequest(
            quizId: quizId,
            userAnswer: QuizMapper.answerToDTO(answer)
        )
        do {
            let dto = try await sdk.learning.quizEval(
                conversationId: conversationId,
                request: request
            )
            return QuizMapper.evaluationToDomain(dto)
        } catch ApeError.api(_, let errorCode, _, _) where errorCode == ApeErrorCode.ERR111.rawValue {
            throw QuizEvaluationError.alreadyAnswered
        }
    }
}
