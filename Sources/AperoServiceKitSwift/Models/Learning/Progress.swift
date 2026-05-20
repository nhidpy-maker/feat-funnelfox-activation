import Foundation

/// Response `GET /learning/progress`.
public struct Progress: Codable, Sendable, Equatable {
    public let totalLessons: Int
    public let completedLessons: Int
    public let availableLessons: Int
    public let lockedLessons: Int
    public let progressPercent: Int
    public let currentLevel: LevelInfo?

    public init(
        totalLessons: Int, completedLessons: Int,
        availableLessons: Int, lockedLessons: Int,
        progressPercent: Int, currentLevel: LevelInfo?
    ) {
        self.totalLessons = totalLessons
        self.completedLessons = completedLessons
        self.availableLessons = availableLessons
        self.lockedLessons = lockedLessons
        self.progressPercent = progressPercent
        self.currentLevel = currentLevel
    }
}

/// Response `GET /learning/rolling-score`.
/// `overallScore` và các dimension score đều null khi `sessionCount < 3`.
public struct RollingScore: Codable, Sendable, Equatable {
    public let computedAt: String
    public let sessionCount: Int
    public let overallScore: Int?
    public let d1PronunciationScore: Int?
    public let d2FluencyScore: Int?
    public let d3GrammarScore: Int?
    public let d4VocabularyScore: Int?
    public let d5TaskScore: Int?
    public let d6RegisterScore: Int?
    public let d1PronunciationFocus: String?
    public let d2FluencyFocus: String?
    public let d3GrammarFocus: String?
    public let d4VocabularyFocus: String?
    public let d5TaskFocus: String?
    public let d6RegisterFocus: String?

    public init(
        computedAt: String, sessionCount: Int,
        overallScore: Int?,
        d1PronunciationScore: Int?, d2FluencyScore: Int?,
        d3GrammarScore: Int?, d4VocabularyScore: Int?,
        d5TaskScore: Int?, d6RegisterScore: Int?,
        d1PronunciationFocus: String?, d2FluencyFocus: String?,
        d3GrammarFocus: String?, d4VocabularyFocus: String?,
        d5TaskFocus: String?, d6RegisterFocus: String?
    ) {
        self.computedAt = computedAt
        self.sessionCount = sessionCount
        self.overallScore = overallScore
        self.d1PronunciationScore = d1PronunciationScore
        self.d2FluencyScore = d2FluencyScore
        self.d3GrammarScore = d3GrammarScore
        self.d4VocabularyScore = d4VocabularyScore
        self.d5TaskScore = d5TaskScore
        self.d6RegisterScore = d6RegisterScore
        self.d1PronunciationFocus = d1PronunciationFocus
        self.d2FluencyFocus = d2FluencyFocus
        self.d3GrammarFocus = d3GrammarFocus
        self.d4VocabularyFocus = d4VocabularyFocus
        self.d5TaskFocus = d5TaskFocus
        self.d6RegisterFocus = d6RegisterFocus
    }
}

/// Response `POST /learning/session/overall`. SDK trả nguyên block `overall_profile`.
public struct OverallProfile: Codable, Sendable, Equatable {
    public let estimatedCEFR: String
    public let d1: Double
    public let d2: Double
    public let d3: Double
    public let d4: Double
    public let d5: Double
    public let d6: Double
    public let strengths: [String]
    public let weaknesses: [String]

    public init(
        estimatedCEFR: String,
        d1: Double, d2: Double, d3: Double,
        d4: Double, d5: Double, d6: Double,
        strengths: [String], weaknesses: [String]
    ) {
        self.estimatedCEFR = estimatedCEFR
        self.d1 = d1; self.d2 = d2; self.d3 = d3
        self.d4 = d4; self.d5 = d5; self.d6 = d6
        self.strengths = strengths
        self.weaknesses = weaknesses
    }

    private enum CodingKeys: String, CodingKey {
        case estimatedCEFR = "estimated_cefr"
        case d1 = "D1", d2 = "D2", d3 = "D3", d4 = "D4", d5 = "D5", d6 = "D6"
        case strengths, weaknesses
    }
}
