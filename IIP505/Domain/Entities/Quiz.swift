//
//  Quiz.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import Foundation

public nonisolated enum QuizType: String, Sendable, Equatable {
    case listenPickMeaning
    case speakTheTarget
    case makeSentences
}

public nonisolated struct QuizOption: Identifiable, Equatable, Sendable {
    public let id: Int
    public let text: String

    public init(id: Int, text: String) {
        self.id = id
        self.text = text
    }
}

public nonisolated struct Quiz: Identifiable, Equatable, Sendable {
    public let id: Int
    public let type: QuizType
    public let word: String
    public let audioUrl: String?
    public let prompt: String?
    public let options: [QuizOption]
    public let correctOptionId: Int
    public let explanation: String?
    public let timeLimitSeconds: Int

    public init(
        id: Int,
        type: QuizType,
        word: String,
        audioUrl: String?,
        prompt: String?,
        options: [QuizOption],
        correctOptionId: Int,
        explanation: String?,
        timeLimitSeconds: Int
    ) {
        self.id = id
        self.type = type
        self.word = word
        self.audioUrl = audioUrl
        self.prompt = prompt
        self.options = options
        self.correctOptionId = correctOptionId
        self.explanation = explanation
        self.timeLimitSeconds = timeLimitSeconds
    }
}
