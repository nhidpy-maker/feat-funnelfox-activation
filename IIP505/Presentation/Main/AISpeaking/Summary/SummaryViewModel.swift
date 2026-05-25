//
//  SummaryViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 18-05-2026.
//

import Foundation
import SwiftUI

@MainActor
@Observable
final class SummaryViewModel: BaseViewModel {
    private(set) var lessonTitle: String
    private(set) var lessonSubCategory: String
    private(set) var lessonCategory: String
    private(set) var overallScore: Int
    private(set) var skills: [SkillProgress]
    private(set) var correctedWords: [SummaryReviewItem]
    private(set) var correctedPhrases: [SummaryReviewItem]
    private(set) var missions: [MissionChecklistItem]
    private(set) var topMistakes: [TopMistakeItem]

    init(
        lessonTitle: String = "First Day at the Office",
        lessonSubCategory: String = "HR Phone Screen",
        lessonCategory: String = "Introduction",
        overallScore: Int = 96,
        skills: [SkillProgress] = SkillProgress.mockSkills,
        correctedWords: [SummaryReviewItem] = SummaryReviewItem.mockWords,
        correctedPhrases: [SummaryReviewItem] = SummaryReviewItem.mockPhrases,
        missions: [MissionChecklistItem] = MissionChecklistItem.mockMissions,
        topMistakes: [TopMistakeItem] = TopMistakeItem.mockTopMistakes
    ) {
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

    var wordsTitle: String {
        "\(correctedWords.filter(\.isCorrect).count)/\(correctedWords.count) corrected words"
    }

    var phrasesTitle: String {
        "\(correctedPhrases.filter(\.isCorrect).count)/\(correctedPhrases.count) corrected phrases"
    }

    var missionsTitle: String {
        "\(missions.filter(\.isCompleted).count)/\(missions.count) mission completed"
    }
}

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
