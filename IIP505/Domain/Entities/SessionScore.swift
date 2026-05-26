//
//  SessionScore.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

/// Domain entity ánh xạ từ `AperoServiceKitSwift.LessonScore` (API v2 — section 5.8).
/// Shape nested mới: scores (V/P/M/LScore), count, dims (D1–D6 + sub-scores),
/// vocab/phrase/missionScores maps, weakestDim/weakestSubDim.
public nonisolated struct SessionScore: Sendable, Hashable {
    // MARK: – Identity
    public let lessonId: String

    // MARK: – Overall + roll-up scores (0–100, float)
    /// LScore — điểm tổng.
    public let overallScore: Double
    /// VScore — roll-up vocab.
    public let vScore: Double
    /// PScore — roll-up phrase.
    public let pScore: Double
    /// MScore — roll-up mission.
    public let mScore: Double

    // MARK: – 6 dimensions (0–100, float)
    public let d1Pronunciation: Double
    public let d2Fluency: Double
    public let d3Grammar: Double
    public let d4Vocabulary: Double
    public let d5Task: Double
    public let d6Register: Double

    /// Sub-dimension scores theo dimension. Key cấp 1: `"D1"…"D6"`.
    /// Key cấp 2: `"D1a"`, `"D1b"`, `"D1c"`, `"D3a"`, … (backend có thể bỏ bớt key).
    public let subDims: [String: [String: Double]]

    // MARK: – Counters
    public let vocabCompleted: Int
    public let vocabTotal: Int
    public let phraseCompleted: Int
    public let phraseTotal: Int
    public let missionCompleted: Int
    public let missionTotal: Int
    public let topMistakesTotal: Int

    // MARK: – Per-item scores (0…1)
    public let vocabScores: [String: Double]
    public let phraseScores: [String: Double]
    public let missionScores: [String: Double]

    // MARK: – Weak points (server-side analysis)
    /// Dimension yếu nhất (`"D1"…"D6"`); `nil` khi chưa đủ dữ liệu.
    public let weakestDim: String?
    /// Sub-dimension yếu nhất (`"D1a"`, …); `nil` khi chưa đủ dữ liệu.
    public let weakestSubDim: String?

    // MARK: – AI feedback
    public let summary: [String]
    /// SDK trả key `toptip` (lowercase); domain dùng tên Swift chuẩn `topTip`.
    public let topTip: String?
    public let topMistakes: [SessionScoreMistake]

    // MARK: – Sibling blocks (cùng cấp với `lessonScore` trong response)
    public let lessonInfo: SessionScoreLessonInfo?
    public let nextLesson: SessionScoreNextLesson?

    // MARK: – Derived fallback
    /// Dimension yếu nhất tính client-side khi `weakestDim` server trả `nil`.
    public var fallbackWeakestDim: (label: String, score: Double) {
        let items: [(String, Double)] = [
            ("Pronunciation", d1Pronunciation),
            ("Fluency",       d2Fluency),
            ("Grammar",       d3Grammar),
            ("Vocabulary",    d4Vocabulary),
            ("Task",          d5Task),
            ("Register",      d6Register),
        ]
        return items.min(by: { $0.1 < $1.1 }) ?? ("Pronunciation", 0)
    }

    public init(
        lessonId: String,
        overallScore: Double,
        vScore: Double,
        pScore: Double,
        mScore: Double,
        d1Pronunciation: Double,
        d2Fluency: Double,
        d3Grammar: Double,
        d4Vocabulary: Double,
        d5Task: Double,
        d6Register: Double,
        subDims: [String: [String: Double]] = [:],
        vocabCompleted: Int = 0,
        vocabTotal: Int = 0,
        phraseCompleted: Int = 0,
        phraseTotal: Int = 0,
        missionCompleted: Int = 0,
        missionTotal: Int = 0,
        topMistakesTotal: Int = 0,
        vocabScores: [String: Double] = [:],
        phraseScores: [String: Double] = [:],
        missionScores: [String: Double] = [:],
        weakestDim: String? = nil,
        weakestSubDim: String? = nil,
        summary: [String] = [],
        topTip: String? = nil,
        topMistakes: [SessionScoreMistake] = [],
        lessonInfo: SessionScoreLessonInfo? = nil,
        nextLesson: SessionScoreNextLesson? = nil
    ) {
        self.lessonId = lessonId
        self.overallScore = overallScore
        self.vScore = vScore
        self.pScore = pScore
        self.mScore = mScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.subDims = subDims
        self.vocabCompleted = vocabCompleted
        self.vocabTotal = vocabTotal
        self.phraseCompleted = phraseCompleted
        self.phraseTotal = phraseTotal
        self.missionCompleted = missionCompleted
        self.missionTotal = missionTotal
        self.topMistakesTotal = topMistakesTotal
        self.vocabScores = vocabScores
        self.phraseScores = phraseScores
        self.missionScores = missionScores
        self.weakestDim = weakestDim
        self.weakestSubDim = weakestSubDim
        self.summary = summary
        self.topTip = topTip
        self.topMistakes = topMistakes
        self.lessonInfo = lessonInfo
        self.nextLesson = nextLesson
    }
}

// MARK: – Supporting domain types

public nonisolated struct SessionScoreMistake: Sendable, Hashable {
    public let wrong: String
    public let correct: String

    public init(wrong: String, correct: String) {
        self.wrong = wrong
        self.correct = correct
    }
}

public nonisolated struct SessionScoreLessonInfo: Sendable, Hashable {
    public let scenarioTitle: String?
    public let contextName: String?
    public let topicName: String?
    /// Cấp độ CEFR, ví dụ "A1".."C2"
    public let level: String?

    public init(
        scenarioTitle: String?,
        contextName: String?,
        topicName: String?,
        level: String?
    ) {
        self.scenarioTitle = scenarioTitle
        self.contextName = contextName
        self.topicName = topicName
        self.level = level
    }
}

public nonisolated struct SessionScoreNextLesson: Sendable, Hashable {
    public let lessonId: String?
    public let scenarioTitle: String?
    public let contextName: String?
    public let topicName: String?
    public let level: String?

    public init(
        lessonId: String?,
        scenarioTitle: String?,
        contextName: String?,
        topicName: String?,
        level: String?
    ) {
        self.lessonId = lessonId
        self.scenarioTitle = scenarioTitle
        self.contextName = contextName
        self.topicName = topicName
        self.level = level
    }
}
