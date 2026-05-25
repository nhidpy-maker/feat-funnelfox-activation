//
//  QuizEvaluation.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

import Foundation

public nonisolated struct QuizEvaluation: Sendable, Hashable {
    public let quizId: String
    public let quizType: LessonQuestionType
    /// 0.0 = wrong, 0.5 = partial, 1.0 = fully correct.
    public let score: Double
    public let feedback: String?
    public let quizCompleted: Int
    public let quizTotal: Int
    public let allQuizCompleted: Bool

    public init(
        quizId: String,
        quizType: LessonQuestionType,
        score: Double,
        feedback: String?,
        quizCompleted: Int,
        quizTotal: Int,
        allQuizCompleted: Bool
    ) {
        self.quizId = quizId
        self.quizType = quizType
        self.score = score
        self.feedback = feedback
        self.quizCompleted = quizCompleted
        self.quizTotal = quizTotal
        self.allQuizCompleted = allQuizCompleted
    }
}
