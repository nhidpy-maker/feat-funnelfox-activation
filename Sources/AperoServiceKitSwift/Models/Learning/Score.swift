import Foundation

/// Score cho 1 dimension (D1..D6) — return từ `POST /learning/session/:convId/score`.
public struct DimensionScore: Codable, Sendable, Equatable {
    public let score: Double
    public let label: String

    public init(score: Double, label: String) {
        self.score = score
        self.label = label
    }
}

/// Map các dimension D1..D6.
public struct DimensionScoreMap: Codable, Sendable, Equatable {
    public let d1: DimensionScore
    public let d2: DimensionScore
    public let d3: DimensionScore
    public let d4: DimensionScore
    public let d5: DimensionScore
    public let d6: DimensionScore

    public init(d1: DimensionScore, d2: DimensionScore, d3: DimensionScore,
                d4: DimensionScore, d5: DimensionScore, d6: DimensionScore) {
        self.d1 = d1; self.d2 = d2; self.d3 = d3
        self.d4 = d4; self.d5 = d5; self.d6 = d6
    }

    private enum CodingKeys: String, CodingKey {
        case d1 = "D1", d2 = "D2", d3 = "D3", d4 = "D4", d5 = "D5", d6 = "D6"
    }
}

/// Scores top-level (chỉ có `L_score` ở phiên bản hiện tại).
public struct LessonScoreScalars: Codable, Sendable, Equatable {
    public let lScore: Int

    public init(lScore: Int) {
        self.lScore = lScore
    }

    private enum CodingKeys: String, CodingKey {
        case lScore = "L_score"
    }
}

/// Response `POST /learning/session/:convId/score`.
/// SDK trả nguyên block `lesson_score` (server bao trong `data.lesson_score`).
public struct LessonScore: Codable, Sendable, Equatable {
    public let scores: LessonScoreScalars
    public let dims: DimensionScoreMap
    public let vocabScores: [String: Double]
    public let phraseScores: [String: Double]
    public let missionScores: [String: Double]
    public let weakestSubDim: String?
    public let summary: [String]
    public let topTip: String?

    public init(
        scores: LessonScoreScalars,
        dims: DimensionScoreMap,
        vocabScores: [String: Double],
        phraseScores: [String: Double],
        missionScores: [String: Double],
        weakestSubDim: String?,
        summary: [String],
        topTip: String?
    ) {
        self.scores = scores
        self.dims = dims
        self.vocabScores = vocabScores
        self.phraseScores = phraseScores
        self.missionScores = missionScores
        self.weakestSubDim = weakestSubDim
        self.summary = summary
        self.topTip = topTip
    }

    private enum CodingKeys: String, CodingKey {
        case scores
        case dims
        case vocabScores = "vocab_scores"
        case phraseScores = "phrase_scores"
        case missionScores = "mission_scores"
        case weakestSubDim = "weakest_sub_dim"
        case summary
        case topTip = "toptip"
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
