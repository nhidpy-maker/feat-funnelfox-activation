//
//  QuizAnswer.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

import Foundation

public nonisolated enum QuizAnswer: Sendable, Hashable {
    case mcq(index: Int)
    case readAloud(text: String)
    case sentenceBuild(sentence: String)

    public var quizType: LessonQuestionType {
        switch self {
        case .mcq:           return .mcq
        case .readAloud:     return .readAloud
        case .sentenceBuild: return .sentenceBuild
        }
    }
}
