//
//  SummaryViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import Foundation
import OSLog
import SwiftUI

@MainActor
@Observable
final class SummaryViewModel: BaseViewModel {
    // MARK: – Lesson header
    private(set) var lessonTitle: String
    private(set) var lessonSubCategory: String
    private(set) var lessonCategory: String
    private(set) var overallScore: Double

    // MARK: – Skill bars
    private(set) var skills: [SkillProgress]

    // MARK: – Counters
    private(set) var vocabCompleted: Int = 0
    private(set) var vocabTotal: Int = 0
    private(set) var phraseCompleted: Int = 0
    private(set) var phraseTotal: Int = 0
    private(set) var missionCompleted: Int = 0
    private(set) var missionTotal: Int = 0

    // MARK: – Per-item lists (build từ vocab/phrase/missionScores)
    private(set) var correctedWords: [SummaryReviewItem]
    private(set) var correctedPhrases: [SummaryReviewItem]
    private(set) var missions: [MissionChecklistItem]

    // MARK: – Feedback
    private(set) var topMistakes: [TopMistakeItem]

    // MARK: – Weak point (server analysis)
    /// Hiển thị badge "cần luyện" — ưu tiên sub-dim, fallback dim.
    private(set) var weakestBadge: String?

    // MARK: – Next lesson
    private(set) var nextLessonId: String? = nil
    private(set) var nextLessonTitle: String = ""
    private(set) var nextLessonCategory: String = ""
    private(set) var nextLessonSubCategory: String = ""

    // MARK: – Loading state
    private(set) var isLoadingScore: Bool = false
    /// True chỉ sau khi chấm điểm THÀNH CÔNG — gate nội dung Summary (QUIZ-06).
    private(set) var hasScore: Bool = false
    /// Đang retry call chấm điểm — hiển thị indicator "Đang kết nối...".
    private(set) var isReconnecting: Bool = false
    /// Hết retry mà vẫn lỗi — ở lại Loading, cho nút "Thử lại đánh giá" (KHÔNG hiện Summary điểm 0).
    private(set) var scoringFailed: Bool = false
    private(set) var loadError: String?
    private(set) var errorToast: String?

    /// Tổng 3 lần thử = 1 lần đầu + `maxScoringRetries` lần retry, backoff exponential.
    private let maxScoringRetries = 2
    private let retryBackoffsNanos: [UInt64] = [2_000_000_000, 4_000_000_000]

    private var scoringTask: Task<Void, Never>?

    private let conversationId: String
    private let speakingSessionUseCase: any SpeakingSessionUseCase

    init(
    conversationId: String,
    speakingSessionUseCase: any SpeakingSessionUseCase,
    lessonTitle: String = "",
    lessonSubCategory: String = "",
    lessonCategory: String = "",
    overallScore: Double = 0,
    skills: [SkillProgress] = [],
    correctedWords: [SummaryReviewItem] = [],
    correctedPhrases: [SummaryReviewItem] = [],
    missions: [MissionChecklistItem] = [],
    topMistakes: [TopMistakeItem] = []
    ) {
        self.conversationId = conversationId
        self.speakingSessionUseCase = speakingSessionUseCase
        self.lessonTitle = lessonTitle
        self.lessonSubCategory = lessonSubCategory
        self.lessonCategory = lessonCategory
        self.overallScore = overallScore
        self.skills = skills
        self.correctedWords = correctedWords
        self.correctedPhrases = correctedPhrases
        self.missions = missions
        self.topMistakes = topMistakes
    }

    // MARK: – Computed titles
    var wordsTitle: String {
        "\(vocabCompleted)/\(vocabTotal) corrected words"
    }

    var phrasesTitle: String {
        "\(phraseCompleted)/\(phraseTotal) corrected phrases"
    }

    var missionsTitle: String {
        "\(missionCompleted)/\(missionTotal) mission completed"
    }

    var topMistakesTitle: String {
        "\(topMistakes.count) Top Mistakes"
    }

    var isEndOfPath: Bool { nextLessonId == nil }

    var nextLessonLabel: String {
        isEndOfPath ? "You've completed the path" : "Next lesson"
    }

    var nextLessonCtaTitle: String {
        isEndOfPath ? "Back to Home" : "Start next lesson"
    }

    func dismissErrorToast() {
        errorToast = nil
    }

    // MARK: – Load

    func load() {
        guard !isLoadingScore, !hasScore else { return }
        startScoring()
    }

    /// User bấm "Thử lại đánh giá" ở màn Loading khi chấm điểm fail.
    func retry() {
        guard !isLoadingScore, !hasScore else { return }
        startScoring()
    }

    /// Huỷ scoring đang chạy (gọi từ View.onDisappear) để không update state sau khi rời màn.
    func cancelScoring() {
        scoringTask?.cancel()
        scoringTask = nil
    }

    private func startScoring() {
        scoringTask?.cancel()
        scoringTask = Task { @MainActor [weak self] in
            await self?.runScoring()
        }
    }

    /// QUIZ-06: gọi API chấm điểm; lỗi thì retry backoff và Ở LẠI Loading —
    /// chỉ mở Summary khi có điểm hợp lệ, KHÔNG bao giờ rơi xuống Summary điểm 0.
    private func runScoring() async {
        isLoadingScore = true
        scoringFailed = false
        isReconnecting = false
        loadError = nil

        var attempt = 0
        while true {
            do {
                let score = try await speakingSessionUseCase.scoreLesson(
                    conversationId: conversationId
                )
                guard !Task.isCancelled else { isLoadingScore = false; return }
                AppLogger.network.info(
                    "scoreLesson ← L=\(score.overallScore) V=\(score.vScore) P=\(score.pScore) M=\(score.mScore) d1=\(score.d1Pronunciation) d2=\(score.d2Fluency) d3=\(score.d3Grammar) d4=\(score.d4Vocabulary) d5=\(score.d5Task) d6=\(score.d6Register)"
                )
                apply(score)
                hasScore = true
                isReconnecting = false
                isLoadingScore = false
                return
            } catch {
                if Task.isCancelled { isLoadingScore = false; return }
                AppLogger.network.error(
                    "scoreLesson failed (attempt \(attempt + 1)): \(String(reflecting: error))"
                )
                guard attempt < maxScoringRetries else {
                    // Hết retry — giữ Loading + cho Thử lại; tuyệt đối không lộ Summary điểm 0.
                    loadError = error.localizedDescription
                    scoringFailed = true
                    isReconnecting = false
                    isLoadingScore = false
                    return
                }
                isReconnecting = true   // hiển thị "Đang kết nối..."
                attempt += 1
                let backoff = retryBackoffsNanos[min(attempt - 1, retryBackoffsNanos.count - 1)]
                try? await Task.sleep(nanoseconds: backoff)
                if Task.isCancelled { isLoadingScore = false; return }
            }
        }
    }

    // MARK: – Apply

    private func apply(_ score: SessionScore) {
        // --- Overall + Skill bars ---
        overallScore = score.overallScore

        let dimValues = [
            score.d1Pronunciation, score.d2Fluency, score.d3Grammar,
            score.d4Vocabulary, score.d5Task, score.d6Register,
        ]
        // Partial Summary fallback: BE không trả D scores → ẩn 6-Dim card.
        if dimValues.allSatisfy({ $0 == 0 }) {
            skills = []
        } else {
            skills = [
                .init(name: "Pronunciation",   value: score.d1Pronunciation, color: Color(hex: "9272F2")),
                .init(name: "Fluency",         value: score.d2Fluency,       color: Color(hex: "F46906")),
                .init(name: "Grammar",         value: score.d3Grammar,       color: Color(hex: "18CFD6")),
                .init(name: "Vocabulary",      value: score.d4Vocabulary,    color: Color(hex: "F66BA7")),
                .init(name: "Task Completion", value: score.d5Task,          color: Color(hex: "42CE0F")),
                .init(name: "Register",        value: score.d6Register,      color: Color(hex: "F66BF4")),
            ]
        }

        // --- Counters ---
        vocabCompleted   = score.vocabCompleted
        vocabTotal       = score.vocabTotal
        phraseCompleted  = score.phraseCompleted
        phraseTotal      = score.phraseTotal
        missionCompleted = score.missionCompleted
        missionTotal     = score.missionTotal

        // --- Per-item lists từ vocab/phrase/missionScores (0…1) ---
        // Sort theo key cho ổn định (JSON object order không guarantee).
        correctedWords = score.vocabScores
        .sorted { $0.key < $1.key }
        .map { SummaryReviewItem(isCorrect: $0.value >= 0.5, title: $0.key) }

        correctedPhrases = score.phraseScores
        .sorted { $0.key < $1.key }
        .map { SummaryReviewItem(isCorrect: $0.value >= 0.5, title: $0.key) }

        missions = score.missionScores
        .sorted { $0.key < $1.key }
        .map { MissionChecklistItem(isCompleted: $0.value >= 0.5, title: $0.key) }

        // --- Top Mistakes (chỉ wrong/correct) ---
        topMistakes = score.topMistakes.map {
            let correction = $0.correct.isEmpty ? "Correction unavailable" : $0.correct
            return TopMistakeItem(mistakeText: $0.wrong, correctionText: correction)
        }

        // --- Weak point ---
        weakestBadge = score.weakestSubDim ?? score.weakestDim

        // --- Lesson info ---
        if let info = score.lessonInfo {
            if let t = info.scenarioTitle, !t.isEmpty { lessonTitle       = t }
            if let c = info.contextName,   !c.isEmpty { lessonSubCategory = c }
            if let tp = info.topicName,    !tp.isEmpty { lessonCategory   = tp }
        }

        // --- Next lesson ---
        nextLessonId         = score.nextLesson?.lessonId
        nextLessonTitle      = score.nextLesson?.scenarioTitle ?? ""
        nextLessonCategory   = score.nextLesson?.topicName    ?? ""
        nextLessonSubCategory = score.nextLesson?.contextName ?? ""
    }
}

// MARK: – Mock extensions (dùng cho Preview / DEBUG)

extension SkillProgress {
    nonisolated static let mockSkills: [SkillProgress] = [
        .init(name: "Pronunciation", value: 20,  color: Color(hex: "9272F2")),
        .init(name: "Fluency",        value: 50,  color: Color(hex: "F46906")),
        .init(name: "Grammar",        value: 100, color: Color(hex: "18CFD6")),
        .init(name: "Vocabulary",     value: 70,  color: Color(hex: "F66BA7")),
        .init(name: "Task Completion",value: 70,  color: Color(hex: "42CE0F")),
        .init(name: "Register",       value: 70,  color: Color(hex: "F66BF4")),
    ]
}

extension SummaryReviewItem {
    nonisolated static let mockWords: [SummaryReviewItem] = [
        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
        .init(isCorrect: false, title: "catch up", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
        .init(isCorrect: false, title: "catch up", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: true,  title: "catch up", subtitles: ["Scenario: Used correctly", "Quiz: Correct"]),
    ]

    nonisolated static let mockPhrases: [SummaryReviewItem] = [
        .init(isCorrect: true,  title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: false, title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: true,  title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: false, title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: true,  title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
        .init(isCorrect: false, title: "Hi, I'm [name] — nice to meet you!", subtitles: ["Scenario: Not used", "Quiz: Incorrect"]),
    ]
}

extension MissionChecklistItem {
    nonisolated static let mockMissions: [MissionChecklistItem] = [
        .init(isCompleted: true,  title: "Introduce your name and your role"),
        .init(isCompleted: true,  title: "Say one thing about where you're from or your background"),
        .init(isCompleted: false, title: "Ask Jamie at least one question back"),
    ]
}

extension TopMistakeItem {
    nonisolated static let mockTopMistakes: [TopMistakeItem] = [
        .init(mistakeText: "I am work in accounting", correctionText: "I work in accounting"),
        .init(mistakeText: "She don't like coffee",   correctionText: "She doesn't like coffee"),
        .init(mistakeText: "I have went there",       correctionText: "I have gone there"),
    ]
}
