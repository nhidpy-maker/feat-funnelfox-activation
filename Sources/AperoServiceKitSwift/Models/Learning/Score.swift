import Foundation

/// 1 lỗi sai user mắc phải trong lesson, gợi ý sửa.
public struct LessonScoreMistake: Codable, Sendable, Equatable {
    public let wrong: String
    public let correct: String

    public init(wrong: String, correct: String) {
        self.wrong = wrong
        self.correct = correct
    }
}

/// Thông tin tóm tắt lesson vừa hoàn thành (hiển thị trong score screen).
public struct LessonScoreLessonInfo: Codable, Sendable, Equatable {
    public let scenarioTitle: String?
    public let contextName: String?
    public let topicName: String?
    public let level: String?

    public init(scenarioTitle: String?, contextName: String?, topicName: String?, level: String?) {
        self.scenarioTitle = scenarioTitle
        self.contextName = contextName
        self.topicName = topicName
        self.level = level
    }
}

/// Lesson kế tiếp được unlock sau khi finalize (LP) hoặc lesson Explore tiếp theo.
/// `null` khi không còn bài kế (LP: đã hoàn thành tất cả; Explore: đang ở C2).
public struct LessonScoreNextLesson: Codable, Sendable, Equatable {
    public let lessonId: String?
    public let scenarioTitle: String?
    public let contextName: String?
    public let topicName: String?
    public let level: String?

    public init(
        lessonId: String?, scenarioTitle: String?,
        contextName: String?, topicName: String?, level: String?
    ) {
        self.lessonId = lessonId
        self.scenarioTitle = scenarioTitle
        self.contextName = contextName
        self.topicName = topicName
        self.level = level
    }
}

/// Response `POST /v1/session/:convId/score` (HTTP 201, API v2 — section 5.8).
///
/// Dùng cho **cả LP và Explore** — backend tự phân biệt qua `conversationId`.
/// Server trả nguyên block dưới `data`, không bọc thêm `lessonScore`.
public struct LessonScore: Codable, Sendable, Equatable {
    public let overallScore: Int
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int
    public let wordCorrect: Int?
    public let wordTotal: Int?
    public let phraseCorrect: Int?
    public let phraseTotal: Int?
    public let missionCompleted: Int?
    public let missionTotal: Int?
    public let summary: [String]
    public let topTip: String?
    public let mistakes: [LessonScoreMistake]?
    public let lesson: LessonScoreLessonInfo?
    public let nextLesson: LessonScoreNextLesson?

    public init(
        overallScore: Int,
        d1Pronunciation: Int, d2Fluency: Int, d3Grammar: Int,
        d4Vocabulary: Int, d5Task: Int, d6Register: Int,
        wordCorrect: Int?, wordTotal: Int?,
        phraseCorrect: Int?, phraseTotal: Int?,
        missionCompleted: Int?, missionTotal: Int?,
        summary: [String], topTip: String?,
        mistakes: [LessonScoreMistake]?,
        lesson: LessonScoreLessonInfo?,
        nextLesson: LessonScoreNextLesson?
    ) {
        self.overallScore = overallScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.wordCorrect = wordCorrect
        self.wordTotal = wordTotal
        self.phraseCorrect = phraseCorrect
        self.phraseTotal = phraseTotal
        self.missionCompleted = missionCompleted
        self.missionTotal = missionTotal
        self.summary = summary
        self.topTip = topTip
        self.mistakes = mistakes
        self.lesson = lesson
        self.nextLesson = nextLesson
    }
}

/// 1 item trong `GET /learning/lessons/:lessonId/scores` (history).
public struct LessonScoreHistoryItem: Codable, Sendable, Equatable {
    public let id: String
    public let overallScore: Int
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int
    public let wordCorrect: Int?
    public let wordTotal: Int?
    public let phraseCorrect: Int?
    public let phraseTotal: Int?
    public let missionCompleted: Int?
    public let missionTotal: Int?
    public let summary: [String]
    public let topTip: String?
    public let createdAt: String

    public init(
        id: String, overallScore: Int,
        d1Pronunciation: Int, d2Fluency: Int, d3Grammar: Int,
        d4Vocabulary: Int, d5Task: Int, d6Register: Int,
        wordCorrect: Int?, wordTotal: Int?,
        phraseCorrect: Int?, phraseTotal: Int?,
        missionCompleted: Int?, missionTotal: Int?,
        summary: [String], topTip: String?, createdAt: String
    ) {
        self.id = id
        self.overallScore = overallScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.wordCorrect = wordCorrect
        self.wordTotal = wordTotal
        self.phraseCorrect = phraseCorrect
        self.phraseTotal = phraseTotal
        self.missionCompleted = missionCompleted
        self.missionTotal = missionTotal
        self.summary = summary
        self.topTip = topTip
        self.createdAt = createdAt
    }
}
