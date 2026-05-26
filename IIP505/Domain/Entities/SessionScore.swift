//
//  SessionScore.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

/// Domain entity ánh xạ từ `AperoServiceKitSwift.LessonScore` (API v2 — section 5.8).
/// Không còn per-item breakdown (vocabScores / phraseScores / missionScores);
/// thay bằng counters và danh sách `mistakes`.
public nonisolated struct SessionScore: Sendable, Hashable {
    public let overallScore: Int
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int
    public let summary: [String]
    public let topTip: String?

    // MARK: – Counters (thay thế dict vocabScores / phraseScores / missionScores cũ)
    public let wordCorrect: Int?
    public let wordTotal: Int?
    public let phraseCorrect: Int?
    public let phraseTotal: Int?
    public let missionCompleted: Int?
    public let missionTotal: Int?

    // MARK: – Trường mới từ API v2
    /// Danh sách lỗi sai kèm phiên bản đúng. Dùng cho TopMistakesCard.
    public let mistakes: [SessionScoreMistake]?

    /// Metadata bài học hiện tại (tiêu đề, ngữ cảnh, chủ đề, cấp độ).
    public let lessonInfo: SessionScoreLessonInfo?

    /// Bài học kế tiếp. `nil` = đã hoàn thành path hoặc Explore session đang ở C2.
    public let nextLesson: SessionScoreNextLesson?

    // MARK: – Derived (client-side, không còn trong SDK)
    /// Dimension yếu nhất trong 6 chiều — tính client-side.
    public var weakestDimension: (label: String, score: Int) {
        let items: [(String, Int)] = [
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
        overallScore: Int,
        d1Pronunciation: Int,
        d2Fluency: Int,
        d3Grammar: Int,
        d4Vocabulary: Int,
        d5Task: Int,
        d6Register: Int,
        summary: [String],
        topTip: String?,
        wordCorrect: Int? = nil,
        wordTotal: Int? = nil,
        phraseCorrect: Int? = nil,
        phraseTotal: Int? = nil,
        missionCompleted: Int? = nil,
        missionTotal: Int? = nil,
        mistakes: [SessionScoreMistake]? = nil,
        lessonInfo: SessionScoreLessonInfo? = nil,
        nextLesson: SessionScoreNextLesson? = nil
    ) {
        self.overallScore = overallScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.summary = summary
        self.topTip = topTip
        self.wordCorrect = wordCorrect
        self.wordTotal = wordTotal
        self.phraseCorrect = phraseCorrect
        self.phraseTotal = phraseTotal
        self.missionCompleted = missionCompleted
        self.missionTotal = missionTotal
        self.mistakes = mistakes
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
