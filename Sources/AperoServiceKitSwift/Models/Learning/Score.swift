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

// MARK: - New v2 nested shape (section 5.8)

/// Điểm tổng hợp của bài học: V/P/M/LScore (0–100, float).
public struct LessonScoreScores: Codable, Sendable, Equatable {
    /// Điểm vocab (0–100).
    public let vScore: Double
    /// Điểm phrase (0–100).
    public let pScore: Double
    /// Điểm mission (0–100).
    public let mScore: Double
    /// Điểm tổng (0–100).
    public let lScore: Double

    enum CodingKeys: String, CodingKey {
        case vScore = "VScore"
        case pScore = "PScore"
        case mScore = "MScore"
        case lScore = "LScore"
    }

    public init(vScore: Double, pScore: Double, mScore: Double, lScore: Double) {
        self.vScore = vScore
        self.pScore = pScore
        self.mScore = mScore
        self.lScore = lScore
    }
}

/// Số vocab / phrase / mission đã hoàn thành và tổng số.
public struct LessonScoreCount: Codable, Sendable, Equatable {
    public let vocabCompleted: Int
    public let vocabTotal: Int
    public let phraseCompleted: Int
    public let phraseTotal: Int
    public let missionCompleted: Int
    public let missionTotal: Int
    public let topMistakesTotal: Int

    public init(
        vocabCompleted: Int, vocabTotal: Int,
        phraseCompleted: Int, phraseTotal: Int,
        missionCompleted: Int, missionTotal: Int,
        topMistakesTotal: Int
    ) {
        self.vocabCompleted = vocabCompleted
        self.vocabTotal = vocabTotal
        self.phraseCompleted = phraseCompleted
        self.phraseTotal = phraseTotal
        self.missionCompleted = missionCompleted
        self.missionTotal = missionTotal
        self.topMistakesTotal = topMistakesTotal
    }
}

/// Dữ liệu điểm của 1 dimension (D1–D6).
/// - `score`: điểm tổng của dimension.
/// - `subScores`: map sub-dimension → điểm (e.g. `["D1a": 0, "D1b": 0, "D1c": 0]`).
public struct LessonScoreDim: Sendable, Equatable {
    public let score: Double
    public let subScores: [String: Double]

    public init(score: Double, subScores: [String: Double] = [:]) {
        self.score = score
        self.subScores = subScores
    }
}

extension LessonScoreDim: Codable {
    private struct AnyKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: AnyKey.self)
        score = try container.decode(Double.self, forKey: AnyKey(stringValue: "score"))
        var subs: [String: Double] = [:]
        for key in container.allKeys where key.stringValue != "score" {
            if let v = try? container.decodeIfPresent(Double.self, forKey: key) {
                subs[key.stringValue] = v
            }
        }
        subScores = subs
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: AnyKey.self)
        try container.encode(score, forKey: AnyKey(stringValue: "score"))
        for (k, v) in subScores {
            try container.encode(v, forKey: AnyKey(stringValue: k))
        }
    }
}

/// Điểm 6 dimensions (D1–D6) của bài học.
/// - D1 = Pronunciation, D2 = Fluency, D3 = Grammar,
///   D4 = Vocabulary, D5 = Task, D6 = Register.
public struct LessonScoreDims: Codable, Sendable, Equatable {
    public let d1: LessonScoreDim
    public let d2: LessonScoreDim
    public let d3: LessonScoreDim
    public let d4: LessonScoreDim
    public let d5: LessonScoreDim
    public let d6: LessonScoreDim

    enum CodingKeys: String, CodingKey {
        case d1 = "D1", d2 = "D2", d3 = "D3"
        case d4 = "D4", d5 = "D5", d6 = "D6"
    }

    public init(
        d1: LessonScoreDim, d2: LessonScoreDim, d3: LessonScoreDim,
        d4: LessonScoreDim, d5: LessonScoreDim, d6: LessonScoreDim
    ) {
        self.d1 = d1; self.d2 = d2; self.d3 = d3
        self.d4 = d4; self.d5 = d5; self.d6 = d6
    }
}

/// Block `lessonScore` trong response `POST /session/:convId/score` (section 5.8).
public struct LessonScoreDetail: Codable, Sendable, Equatable {
    /// Ref của lesson vừa hoàn thành (e.g. `"lesson.001"`).
    public let lessonId: String
    /// Điểm tổng hợp V/P/M/LScore.
    public let scores: LessonScoreScores
    /// Số vocab / phrase / mission đã làm.
    public let count: LessonScoreCount
    /// Điểm từng dimension D1–D6 kèm sub-scores.
    public let dims: LessonScoreDims
    /// Map vocab → score (0–1).
    public let vocabScores: [String: Double]
    /// Map phrase → score (0–1).
    public let phraseScores: [String: Double]
    /// Map mission title → score (0–1).
    public let missionScores: [String: Double]
    /// Dimension yếu nhất (D1–D6); `null` khi chưa đủ dữ liệu.
    public let weakestDim: String?
    /// Sub-dimension yếu nhất (e.g. `"D1a"`); `null` khi chưa đủ dữ liệu.
    public let weakestSubDim: String?
    /// Mảng nhận xét tổng quan từ AI.
    public let summary: [String]
    /// Gợi ý cải thiện chính; `null` nếu không có.
    public let toptip: String?
    /// Top lỗi sai user mắc phải.
    public let topMistakes: [LessonScoreMistake]

    public init(
        lessonId: String,
        scores: LessonScoreScores,
        count: LessonScoreCount,
        dims: LessonScoreDims,
        vocabScores: [String: Double],
        phraseScores: [String: Double],
        missionScores: [String: Double],
        weakestDim: String?,
        weakestSubDim: String?,
        summary: [String],
        toptip: String?,
        topMistakes: [LessonScoreMistake]
    ) {
        self.lessonId = lessonId
        self.scores = scores
        self.count = count
        self.dims = dims
        self.vocabScores = vocabScores
        self.phraseScores = phraseScores
        self.missionScores = missionScores
        self.weakestDim = weakestDim
        self.weakestSubDim = weakestSubDim
        self.summary = summary
        self.toptip = toptip
        self.topMistakes = topMistakes
    }
}

/// Response `POST /v1/session/:convId/score` (HTTP 201, API v2 — section 5.8).
///
/// Dùng cho **cả LP và Explore** — backend tự phân biệt qua `conversationId`.
/// `data` bọc `{ lessonScore, lesson, nextLesson }`.
///
/// - `lessonScore`: chi tiết điểm số, counts, dims, vocab/phrase/mission scores.
/// - `lesson`: thông tin scenario vừa hoàn thành.
/// - `nextLesson`: bài kế được unlock (`null` khi đã hoàn thành tất cả).
public struct LessonScore: Codable, Sendable, Equatable {
    public let lessonScore: LessonScoreDetail
    public let lesson: LessonScoreLessonInfo?
    public let nextLesson: LessonScoreNextLesson?

    public init(
        lessonScore: LessonScoreDetail,
        lesson: LessonScoreLessonInfo?,
        nextLesson: LessonScoreNextLesson?
    ) {
        self.lessonScore = lessonScore
        self.lesson = lesson
        self.nextLesson = nextLesson
    }
}

// MARK: - Score History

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
