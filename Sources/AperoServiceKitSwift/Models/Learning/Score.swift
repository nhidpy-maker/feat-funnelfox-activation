import Foundation

/// Score cho 1 dimension (D1..D6) — return từ `POST /learning/session/:convId/score` (API v2).
///
/// `subScores` chứa các sub-dimensions tuỳ theo D:
/// - D1: `D1a`, `D1b`, `D1c`
/// - D2: `D2a`, `D2b`, `D2c`
/// - D3: `D3a`, `D3b`
/// - D4: `D4a`, `D4b`
/// - D5: `D5a`, `D5b`
/// - D6: `D6a`, `D6b`
public struct DimensionScore: Sendable, Equatable {
    public let score: Double
    public let subScores: [String: Double]

    public init(score: Double, subScores: [String: Double]) {
        self.score = score
        self.subScores = subScores
    }
}

extension DimensionScore: Codable {
    private struct DynamicKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: DynamicKey.self)
        var score: Double = 0
        var subs: [String: Double] = [:]
        for key in c.allKeys {
            if key.stringValue == "score" {
                score = try c.decode(Double.self, forKey: key)
            } else {
                subs[key.stringValue] = try c.decode(Double.self, forKey: key)
            }
        }
        self.score = score
        self.subScores = subs
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: DynamicKey.self)
        try c.encode(score, forKey: DynamicKey(stringValue: "score"))
        for (k, v) in subScores {
            try c.encode(v, forKey: DynamicKey(stringValue: k))
        }
    }
}

/// Map 6 dimensions D1..D6.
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

/// Score summary của lesson (V/P/M/LScore — API v2).
///
/// Server có thể trả decimal (vd `MScore: 83.33`, `LScore: 69.17`) — dùng `Double` để
/// nhận cả int và float từ AI engine scoring.
public struct LessonScoreSummary: Codable, Sendable, Equatable {
    public let vScore: Double
    public let pScore: Double
    public let mScore: Double
    public let lScore: Double

    public init(vScore: Double, pScore: Double, mScore: Double, lScore: Double) {
        self.vScore = vScore
        self.pScore = pScore
        self.mScore = mScore
        self.lScore = lScore
    }

    private enum CodingKeys: String, CodingKey {
        case vScore = "VScore"
        case pScore = "PScore"
        case mScore = "MScore"
        case lScore = "LScore"
    }
}

/// Response `POST /learning/session/:convId/score` (API v2 — HTTP 201).
///
/// SDK trả nguyên block `lessonScore` (server bao trong `data.lessonScore`).
public struct LessonScore: Codable, Sendable, Equatable {
    public let lessonId: String
    public let scores: LessonScoreSummary
    public let dims: DimensionScoreMap
    public let vocabScores: [String: Double]
    public let phraseScores: [String: Double]
    public let missionScores: [String: Double]
    public let weakestDim: String?
    public let weakestSubDim: String?
    public let summary: [String]
    public let topTip: String?

    public init(
        lessonId: String,
        scores: LessonScoreSummary,
        dims: DimensionScoreMap,
        vocabScores: [String: Double],
        phraseScores: [String: Double],
        missionScores: [String: Double],
        weakestDim: String?,
        weakestSubDim: String?,
        summary: [String],
        topTip: String?
    ) {
        self.lessonId = lessonId
        self.scores = scores
        self.dims = dims
        self.vocabScores = vocabScores
        self.phraseScores = phraseScores
        self.missionScores = missionScores
        self.weakestDim = weakestDim
        self.weakestSubDim = weakestSubDim
        self.summary = summary
        self.topTip = topTip
    }

    private enum CodingKeys: String, CodingKey {
        case lessonId
        case scores
        case dims
        case vocabScores
        case phraseScores
        case missionScores
        case weakestDim
        case weakestSubDim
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
