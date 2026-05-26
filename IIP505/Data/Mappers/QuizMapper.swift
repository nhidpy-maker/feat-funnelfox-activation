//
//  QuizMapper.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated enum QuizMapper {

    static func questionToDomain(_ dto: AperoServiceKitSwift.Question) -> LessonQuestion {
        LessonQuestion(
            id: dto.id,
            type: questionTypeToDomain(dto.type),
            order: dto.order ?? 0,
            prompt: dto.prompt,
            quizTime: dto.quizTime,
            payload: payloadToDomain(dto.payload)
        )
    }

    static func answerToDTO(_ answer: QuizAnswer) -> UserAnswer {
        switch answer {
        case .mcq(let index):           return .index(index)
        case .readAloud(let text):      return .text(text)
        case .sentenceBuild(let text):  return .text(text)
        }
    }

    static func evaluationToDomain(_ dto: QuizEvalResponse) -> QuizEvaluation {
        QuizEvaluation(
            quizId: dto.quizId,
            quizType: questionTypeToDomain(dto.quizType),
            score: dto.score,
            feedback: dto.feedback,
            quizCompleted: dto.quizCompleted,
            quizTotal: dto.quizTotal,
            allQuizCompleted: dto.allQuizCompleted
        )
    }

    private static func questionTypeToDomain(_ type: AperoServiceKitSwift.QuizType) -> LessonQuestionType {
        switch type {
        case .mcq:           return .mcq
        case .readAloud:     return .readAloud
        case .sentenceBuild: return .sentenceBuild
        }
    }

    private static func payloadToDomain(_ payload: AperoServiceKitSwift.QuizPayload) -> LessonQuizPayload {
        switch payload {
        case .mcq(let options, let correctIndex):
            return .mcq(options: options, correctIndex: correctIndex)
        case .readAloud(let promptDisplay):
            return .readAloud(promptDisplay: promptDisplay)
        case .sentenceBuild(let wordGiven, let examples):
            return .sentenceBuild(wordsGiven: wordGiven, examples: examples)
        case .unknown:
            return .mcq(options: [], correctIndex: 0)
        }
    }
}
