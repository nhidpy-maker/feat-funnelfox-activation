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
    private(set) var overallScore: Int

    // MARK: – Skill bars
    private(set) var skills: [SkillProgress]

    // MARK: – Counters (API v2 không còn per-item breakdown)
    private(set) var wordCorrect: Int = 0
    private(set) var wordTotal: Int = 0
    private(set) var phraseCorrect: Int = 0
    private(set) var phraseTotal: Int = 0
    private(set) var missionCompleted: Int = 0
    private(set) var missionTotal: Int = 0

    // MARK: – Per-item lists (để trống — SDK không trả per-item nữa)
    private(set) var correctedWords: [SummaryReviewItem]
    private(set) var correctedPhrases: [SummaryReviewItem]
    private(set) var missions: [MissionChecklistItem]

    // MARK: – Feedback
    private(set) var topMistakes: [TopMistakeItem]

    // MARK: – Next lesson
    private(set) var nextLessonId: String? = nil
    private(set) var nextLessonTitle: String = ""
    private(set) var nextLessonCategory: String = ""
    private(set) var nextLessonSubCategory: String = ""

    // MARK: – Loading state
    private(set) var isLoadingScore: Bool = false
    private(set) var loadError: String?

    private let conversationId: String
    private let speakingSessionUseCase: any SpeakingSessionUseCase

    init(
        conversationId: String,
        speakingSessionUseCase: any SpeakingSessionUseCase,
        lessonTitle: String = "First Day at the Office",
        lessonSubCategory: String = "HR Phone Screen",
        lessonCategory: String = "Introduction",
        overallScore: Int = 0,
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

    // MARK: – Computed titles (dùng counters thay vì đếm từ danh sách)
    var wordsTitle: String {
        "\(wordCorrect)/\(wordTotal) corrected words"
    }

    var phrasesTitle: String {
        "\(phraseCorrect)/\(phraseTotal) corrected phrases"
    }

    var missionsTitle: String {
        "\(missionCompleted)/\(missionTotal) mission completed"
    }

    // MARK: – Load

    func load() async {
        guard !isLoadingScore else { return }
        isLoadingScore = true
        loadError = nil
        do {
            let score = try await speakingSessionUseCase.scoreLesson(
                conversationId: conversationId
            )
            AppLogger.network.info(
                "scoreLesson ← overall=\(score.overallScore) d1=\(score.d1Pronunciation) d2=\(score.d2Fluency) d3=\(score.d3Grammar) d4=\(score.d4Vocabulary) d5=\(score.d5Task) d6=\(score.d6Register)"
            )
            apply(score)
        } catch {
            AppLogger.network.error("scoreLesson failed: \(String(reflecting: error))")
            loadError = error.localizedDescription
        }
        isLoadingScore = false
    }

    // MARK: – Apply

    private func apply(_ score: SessionScore) {
        // --- Overall + Skill bars ---
        overallScore = score.overallScore
        skills = [
            .init(name: "Pronounciation",  value: score.d1Pronunciation, color: Color(hex: "9272F2")),
            .init(name: "Fluency",         value: score.d2Fluency,       color: Color(hex: "F46906")),
            .init(name: "Grammar",         value: score.d3Grammar,       color: Color(hex: "18CFD6")),
            .init(name: "Vocabulary",      value: score.d4Vocabulary,    color: Color(hex: "F66BA7")),
            .init(name: "Task Completion", value: score.d5Task,          color: Color(hex: "42CE0F")),
            .init(name: "Register",        value: score.d6Register,      color: Color(hex: "F66BF4")),
        ]

        // --- Word / phrase / mission counters ---
        wordCorrect      = score.wordCorrect      ?? 0
        wordTotal        = score.wordTotal        ?? 0
        phraseCorrect    = score.phraseCorrect    ?? 0
        phraseTotal      = score.phraseTotal      ?? 0
        missionCompleted = score.missionCompleted ?? 0
        missionTotal     = score.missionTotal     ?? 0
        // Per-item lists để trống — SDK không còn trả per-item breakdown
        correctedWords   = []
        correctedPhrases = []
        missions         = []

        // --- Top Mistakes: dùng score.mistakes (mới) + topTip + summary ---
        var feedbackItems: [TopMistakeItem] = []
        if let mistakes = score.mistakes, !mistakes.isEmpty {
            feedbackItems += mistakes.map {
                TopMistakeItem(mistakeText: $0.wrong, correctionText: $0.correct)
            }
        }
        if let tip = score.topTip, !tip.isEmpty {
            feedbackItems.append(TopMistakeItem(mistakeText: "💡 Top Tip", correctionText: tip))
        }
        feedbackItems += score.summary.map { TopMistakeItem(mistakeText: "", correctionText: $0) }
        topMistakes = feedbackItems

        // --- Lesson info (tiêu đề, ngữ cảnh, chủ đề từ API) ---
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

// MARK: – Mock extensions (dùng cho Preview / DEBUG)

extension SkillProgress {
    nonisolated static let mockSkills: [SkillProgress] = [
        .init(name: "Pronounciation", value: 20,  color: Color(hex: "9272F2")),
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
