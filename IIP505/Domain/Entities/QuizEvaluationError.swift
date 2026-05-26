//
//  QuizEvaluationError.swift
//  IIP505
//

import Foundation

public enum QuizEvaluationError: Error, Sendable, Equatable {
    /// BE đã chấm quiz này từ trước (HTTP 409 / ERR111). Client chấm local từ payload.
    case alreadyAnswered
}
