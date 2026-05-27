//
//  QuizAnswerState.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

enum QuizAnswerState: Sendable, Equatable {
    case none
    case correct
    case incorrect
    /// Free-text (READ_ALOUD / SENTENCE_BUILD) đã gửi BE chấm — không tiết lộ đúng/sai.
    case submitted
}
