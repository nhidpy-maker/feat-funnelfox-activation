//
//  HomeViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import Observation
import OSLog
import SwiftUI
import FactoryKit

// MARK: - Models

struct LessonScoreDetail {
    let overallScore: Double
    let skills: [SkillProgress]
}

struct LearningPathItem: Identifiable {
    let id: String
    let title: String
    let category: String
    let subcategory: String
    let state: LearningPathItemState
    let scoreDetail: LessonScoreDetail?
    let checkpoint: LessonCheckpoint?
}

enum AssessmentLevel {
    case good
    case medium
    case bad

    var color: Color {
        switch self {
        case .good: Color(hex: "16D38E")
        case .medium: Color(hex: "EFAA28")
        case .bad: Color(hex: "E24646")
        }
    }
}

enum LearningPathItemState {
    case completed(AssessmentLevel)
    case current
    case locked

    var circleColor: Color {
        switch self {
        case .completed(let level): level.color
        case .current: AppColor.Brand.primary
        case .locked: AppColor.LearningPath.locked
        }
    }

    var titleColor: Color {
        switch self {
        case .completed(let level): level.color
        case .current: AppColor.Brand.primary
        case .locked: AppColor.textTertiary
        }
    }

    var icon: String {
        switch self {
        case .completed: "ic_lesson_star"
        case .current: "ic_lesson_play"
        case .locked: "ic_lesson_locked"
        }
    }
}

// MARK: - ViewModel

@MainActor
@Observable
class HomeViewModel: BaseViewModel {
    var streak: Int = 2
    var isPro: Bool = true
    private(set) var weeklyTarget: WeeklyTarget?
    private(set) var state: ViewState<[LearningPathItem]> = .idle

    @ObservationIgnored
    @Injected(\.getLessonsUseCase) private var getLessonsUseCase

    @ObservationIgnored
    @Injected(\.getWeeklyTargetUseCase) private var getWeeklyTargetUseCase

    init() {
        Task { await loadLessons() }
        Task { await loadWeeklyTarget() }
    }

    func loadLessons() async {
        state = .loading
        do {
            let lessons = try await getLessonsUseCase.execute()
            state = .loaded(lessons.map { $0.toLearningPathItem() })
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func loadWeeklyTarget() async {
        do {
            weeklyTarget = try await getWeeklyTargetUseCase.execute()
        } catch {
            AppLogger.app.error("Failed to load weekly target: \(error.localizedDescription)")
        }
    }
}

// MARK: - Mapping

private extension Lesson {
    func toLearningPathItem() -> LearningPathItem {
        LearningPathItem(
            id: id,
            title: scenario.title,
            category: context.name,
            subcategory: topic.name,
            state: status.toLearningPathItemState(score: lastScore?.overallScore),
            scoreDetail: lastScore?.toScoreDetail(),
            checkpoint: checkpoint
        )
    }
}

private extension LessonStatus {
    func toLearningPathItemState(score: Int?) -> LearningPathItemState {
        switch self {
        case .completed:
            return .completed(AssessmentLevel(score: score ?? 0))
        case .available:
            return .current
        case .locked, .upcoming:
            return .locked
        }
    }
}

private extension AssessmentLevel {
    init(score: Int) {
        if score >= 80 { self = .good }
        else if score >= 60 { self = .medium }
        else { self = .bad }
    }
}

extension LessonScore {
    func toScoreDetail() -> LessonScoreDetail {
        LessonScoreDetail(
            overallScore: Double(overallScore),
            skills: [
                SkillProgress(name: "Pronunciation",    value: Double(d1Pronunciation), color: Color(hex: "9272F2")),
                SkillProgress(name: "Fluency",          value: Double(d2Fluency),       color: Color(hex: "F46906")),
                SkillProgress(name: "Grammar",          value: Double(d3Grammar),       color: Color(hex: "18CFD6")),
                SkillProgress(name: "Vocabulary",       value: Double(d4Vocabulary),    color: Color(hex: "F66BA7")),
                SkillProgress(name: "Task Completion",  value: Double(d5Task),          color: Color(hex: "42CE0F")),
                SkillProgress(name: "Register",         value: Double(d6Register),      color: Color(hex: "F66BF4")),
            ]
        )
    }
}
