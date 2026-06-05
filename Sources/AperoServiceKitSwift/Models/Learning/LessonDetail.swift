import Foundation

/// Nguồn fetch lesson detail (`?source=`).
///
/// Truyền `.explore` để bypass LP lock check khi fetch lesson trong Explore flow
/// (§5.3 / §11). Mặc định (nil) là LP — không gửi query param.
public enum LessonSource: String, Sendable {
    case explore
}

/// CEFR level info đính kèm `LessonDetail.level`.
public struct LevelInfo: Codable, Sendable, Equatable {
    public let code: String
    public let label: String

    public init(code: String, label: String) {
        self.code = code
        self.label = label
    }
}

/// Vocabulary item trong lesson detail.
public struct Vocabulary: Codable, Sendable, Equatable {
    public let id: String
    public let vocabularyDisplay: String
    public let wordType: String?
    public let definitionTarget: String?
    /// Định nghĩa theo ngôn ngữ mẹ đẻ của người học.
    public let definitionNative: String?
    public let phonetic: String?
    public let audioUrl: String?
    public let order: Int?

    public init(
        id: String,
        vocabularyDisplay: String,
        wordType: String?,
        definitionTarget: String?,
        definitionNative: String? = nil,
        phonetic: String?,
        audioUrl: String? = nil,
        order: Int?
    ) {
        self.id = id
        self.vocabularyDisplay = vocabularyDisplay
        self.wordType = wordType
        self.definitionTarget = definitionTarget
        self.definitionNative = definitionNative
        self.phonetic = phonetic
        self.audioUrl = audioUrl
        self.order = order
    }
}

/// Phrase item trong lesson detail.
public struct Phrase: Codable, Sendable, Equatable {
    public let id: String
    public let text: String
    /// Nghĩa theo ngôn ngữ đích (target language).
    public let meaningTarget: String?
    /// Nghĩa theo ngôn ngữ mẹ đẻ (native language).
    public let meaningNative: String?
    public let audioUrl: String?
    public let order: Int?

    public init(
        id: String,
        text: String,
        meaningTarget: String? = nil,
        meaningNative: String? = nil,
        audioUrl: String?,
        order: Int?
    ) {
        self.id = id
        self.text = text
        self.meaningTarget = meaningTarget
        self.meaningNative = meaningNative
        self.audioUrl = audioUrl
        self.order = order
    }
}

/// Loại quiz.
public enum QuizType: String, Codable, Sendable {
    case mcq = "MCQ"
    case readAloud = "READ_ALOUD"
    case sentenceBuild = "SENTENCE_BUILD"
}

/// Payload polymorphic theo `QuizType` (xem `Question.payload`).
public enum QuizPayload: Sendable, Equatable {
    case mcq(options: [String], correctIndex: Int)
    case readAloud(promptDisplay: String)
    case sentenceBuild(wordGiven: [String], examples: [String])
    /// Fallback nếu server trả type không biết — giữ raw JSON cho debug.
    case unknown
}

/// Question trong lesson detail.
///
/// `id` = quiz ref (vd `"quiz.001"`) — khớp 1:1 với items trong
/// `selectedQuizIds` từ SSE `lesson_turn`/`stream_end`.
///
/// `prompt` nullable — `READ_ALOUD` và `SENTENCE_BUILD` thường để `nil`,
/// `MCQ` luôn có prompt.
public struct Question: Sendable, Equatable {
    public let id: String
    public let type: QuizType
    public let order: Int?
    public let prompt: String?
    public let quizTime: Int?
    public let payload: QuizPayload

    public init(
        id: String,
        type: QuizType,
        order: Int?,
        prompt: String?,
        quizTime: Int?,
        payload: QuizPayload
    ) {
        self.id = id
        self.type = type
        self.order = order
        self.prompt = prompt
        self.quizTime = quizTime
        self.payload = payload
    }
}

extension Question: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, type, order, prompt, quizTime, payload
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.type = try c.decode(QuizType.self, forKey: .type)
        self.order = try c.decodeIfPresent(Int.self, forKey: .order)
        self.prompt = try c.decodeIfPresent(String.self, forKey: .prompt)
        self.quizTime = try c.decodeIfPresent(Int.self, forKey: .quizTime)

        // Decode payload theo type
        switch self.type {
        case .mcq:
            let p = try c.decode(MCQPayload.self, forKey: .payload)
            self.payload = .mcq(options: p.options, correctIndex: p.correctIndex)
        case .readAloud:
            let p = try c.decode(ReadAloudPayload.self, forKey: .payload)
            self.payload = .readAloud(promptDisplay: p.promptDisplay)
        case .sentenceBuild:
            let p = try c.decode(SentenceBuildPayload.self, forKey: .payload)
            self.payload = .sentenceBuild(wordGiven: p.wordGiven, examples: p.examples)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(type, forKey: .type)
        try c.encodeIfPresent(order, forKey: .order)
        try c.encodeIfPresent(prompt, forKey: .prompt)
        try c.encodeIfPresent(quizTime, forKey: .quizTime)
        switch payload {
        case .mcq(let options, let correctIndex):
            try c.encode(MCQPayload(options: options, correctIndex: correctIndex), forKey: .payload)
        case .readAloud(let promptDisplay):
            try c.encode(ReadAloudPayload(promptDisplay: promptDisplay, options: []), forKey: .payload)
        case .sentenceBuild(let wordGiven, let examples):
            try c.encode(SentenceBuildPayload(wordGiven: wordGiven, examples: examples), forKey: .payload)
        case .unknown:
            break
        }
    }

    private struct MCQPayload: Codable {
        let options: [String]
        let correctIndex: Int
    }
    private struct ReadAloudPayload: Codable {
        let promptDisplay: String
        let options: [String]?
    }
    private struct SentenceBuildPayload: Codable {
        let wordGiven: [String]
        let examples: [String]
    }
}

/// Response `GET /learning/lessons/:lessonId`.
///
/// Flow gọi 2 lần (v2):
/// - Trước session: `questions` rỗng (LLM chưa chọn).
/// - Sau `stream_end` với `isFinished: true`: `questions` đã populate.
public struct LessonDetail: Codable, Sendable, Equatable {
    public let id: String
    public let lessonRef: String
    public let intro: String?
    public let introAudioUrl: String?
    /// `true` = lesson **đã học xong nhưng chưa score** — talk xong + mọi quiz đã trả lời
    /// (`allQuizCompleted: true` ở quiz-eval cuối) nhưng `POST /session/:convId/score` chưa gọi
    /// (vd app bị kill ngay sau quiz cuối). FE phải gọi score với `pendingScoreConversationId`,
    /// **không** cho user học lại. `false` = không có gì để score (chưa học, hoặc đã score). (§5.3)
    public let pendingScore: Bool
    /// `conversationId` cần truyền vào `POST /learning/session/:convId/score` khi
    /// `pendingScore == true`; `nil` khi `pendingScore == false`. (§5.3)
    public let pendingScoreConversationId: String?
    public let timeTalk: Int?
    public let timeQuiz: Int?
    public let scenario: Scenario
    public let level: LevelInfo
    public let missions: [Mission]
    public let vocabulary: [Vocabulary]
    public let phrases: [Phrase]
    public let questions: [Question]

    public init(
        id: String, lessonRef: String,
        intro: String?, introAudioUrl: String? = nil,
        pendingScore: Bool = false, pendingScoreConversationId: String? = nil,
        timeTalk: Int?, timeQuiz: Int?,
        scenario: Scenario, level: LevelInfo,
        missions: [Mission], vocabulary: [Vocabulary],
        phrases: [Phrase], questions: [Question]
    ) {
        self.id = id
        self.lessonRef = lessonRef
        self.intro = intro
        self.introAudioUrl = introAudioUrl
        self.pendingScore = pendingScore
        self.pendingScoreConversationId = pendingScoreConversationId
        self.timeTalk = timeTalk
        self.timeQuiz = timeQuiz
        self.scenario = scenario
        self.level = level
        self.missions = missions
        self.vocabulary = vocabulary
        self.phrases = phrases
        self.questions = questions
    }

    private enum CodingKeys: String, CodingKey {
        case id, lessonRef, intro, introAudioUrl
        case pendingScore, pendingScoreConversationId
        case timeTalk, timeQuiz, scenario, level
        case missions, vocabulary, phrases, questions
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.lessonRef = try c.decode(String.self, forKey: .lessonRef)
        self.intro = try c.decodeIfPresent(String.self, forKey: .intro)
        self.introAudioUrl = try c.decodeIfPresent(String.self, forKey: .introAudioUrl)
        // Default `false`/`nil` cho payload cũ (pre-v2) không có 2 field này.
        self.pendingScore = try c.decodeIfPresent(Bool.self, forKey: .pendingScore) ?? false
        self.pendingScoreConversationId = try c.decodeIfPresent(String.self, forKey: .pendingScoreConversationId)
        self.timeTalk = try c.decodeIfPresent(Int.self, forKey: .timeTalk)
        self.timeQuiz = try c.decodeIfPresent(Int.self, forKey: .timeQuiz)
        self.scenario = try c.decode(Scenario.self, forKey: .scenario)
        self.level = try c.decode(LevelInfo.self, forKey: .level)
        self.missions = try c.decode([Mission].self, forKey: .missions)
        self.vocabulary = try c.decode([Vocabulary].self, forKey: .vocabulary)
        self.phrases = try c.decode([Phrase].self, forKey: .phrases)
        self.questions = try c.decode([Question].self, forKey: .questions)
    }
}
