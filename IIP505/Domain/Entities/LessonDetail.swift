//
//  LessonDetail.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

import Foundation

public nonisolated struct LessonDetail: Identifiable, Sendable, Hashable {
    public let id: String
    public let lessonRef: String
    public let intro: String?
    public let introAudioUrl: String?
    /// Total seconds for the conversation phase. `nil` means no limit.
    public let timeTalk: Int?
    /// Total seconds for the quiz phase. `nil` means no limit.
    public let timeQuiz: Int?
    public let scenario: LessonScenario
    public let level: CEFRLevel
    public let missions: [LessonMission]
    public let vocabulary: [LessonVocabulary]
    public let phrases: [LessonPhrase]
    public let questions: [LessonQuestion]
    /// `true` = bài đã học xong (talk + quiz) nhưng CHƯA chấm điểm — FE phải gọi
    /// `POST /session/:pendingScoreConversationId/score` thay vì cho học lại. (§5.3)
    public let pendingScore: Bool
    /// Conversation cần chấm điểm khi `pendingScore == true`; `nil` khi `false`.
    public let pendingScoreConversationId: String?

    public init(
        id: String,
        lessonRef: String,
        intro: String?,
        introAudioUrl: String? = nil,
        timeTalk: Int?,
        timeQuiz: Int?,
        scenario: LessonScenario,
        level: CEFRLevel,
        missions: [LessonMission],
        vocabulary: [LessonVocabulary],
        phrases: [LessonPhrase],
        questions: [LessonQuestion],
        pendingScore: Bool = false,
        pendingScoreConversationId: String? = nil
    ) {
        self.id = id
        self.lessonRef = lessonRef
        self.intro = intro
        self.introAudioUrl = introAudioUrl
        self.timeTalk = timeTalk
        self.timeQuiz = timeQuiz
        self.scenario = scenario
        self.level = level
        self.missions = missions
        self.vocabulary = vocabulary
        self.phrases = phrases
        self.questions = questions
        self.pendingScore = pendingScore
        self.pendingScoreConversationId = pendingScoreConversationId
    }
}

public nonisolated enum CEFRLevel: String, Sendable, Hashable, CaseIterable {
    case a0 = "A0"
    case a1 = "A1"
    case
        a2 = "A2"
    case
        b1 = "B1"
    case
        b2 = "B2"
    case
        c1 = "C1"
    case
        c2 = "C2"

    public init?(loose value: String) {
        self.init(rawValue: value.uppercased())
    }

    var talkDurationInSec: Int {
        switch self {
        case .a0, .a1, .a2: return 300
        case .b1, .b2: return 420
        case .c1, .c2: return 600
        }
    }

}

public nonisolated struct LessonVocabulary: Identifiable, Sendable, Hashable {
    public let id: String
    public let display: String
    public let wordType: String?
    public let definition: String?
    public let definitionNative: String?
    public let phonetic: String?
    public let audioUrl: String?
    public let order: Int

    public init(
        id: String,
        display: String,
        wordType: String?,
        definition: String?,
        definitionNative: String? = nil,
        phonetic: String?,
        audioUrl: String? = nil,
        order: Int
    ) {
        self.id = id
        self.display = display
        self.wordType = wordType
        self.definition = definition
        self.definitionNative = definitionNative
        self.phonetic = phonetic
        self.audioUrl = audioUrl
        self.order = order
    }
}

public nonisolated struct LessonPhrase: Identifiable, Sendable, Hashable {
    public let id: String
    public let text: String
    public let meaningTarget: String?
    public let meaningNative: String?
    public let audioUrl: String?
    public let order: Int

    public init(id: String, text: String, meaningTarget: String? = nil, meaningNative: String? = nil, audioUrl: String?, order: Int) {
        self.id = id
        self.text = text
        self.meaningTarget = meaningTarget
        self.meaningNative = meaningNative
        self.audioUrl = audioUrl
        self.order = order
    }
}

public enum LessonQuestionType: String, Sendable, Hashable {
    case mcq = "MCQ"
    case readAloud = "READ_ALOUD"
    case sentenceBuild = "SENTENCE_BUILD"
}

public enum LessonQuizPayload: Sendable, Hashable {
    case mcq(options: [String], correctIndex: Int)
    case readAloud(promptDisplay: String)
    case sentenceBuild(wordsGiven: [String], examples: [String])
}

public nonisolated struct LessonQuestion: Identifiable, Sendable, Hashable {
    public let id: String
    public let type: LessonQuestionType
    public let order: Int
    public let prompt: String?
    /// Per-question time limit in seconds. `nil` means no limit.
    public let quizTime: Int?
    public let payload: LessonQuizPayload

    public init(
        id: String,
        type: LessonQuestionType,
        order: Int,
        prompt: String?,
        quizTime: Int?,
        payload: LessonQuizPayload
    ) {
        self.id = id
        self.type = type
        self.order = order
        self.prompt = prompt
        self.quizTime = quizTime
        self.payload = payload
    }
}
