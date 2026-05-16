//
//  HomeViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import Observation
import SwiftUI

// MARK: - Models

struct LearningPathItem: Identifiable {
    let id: UUID
    let title: String
    let category: String
    let subcategory: String
    let state: LearningPathItemState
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
    var personalTarget: String =
        "I can join online discussions (Reddit, Discord, etc.) and express opinions clearly"
    var learningPath: [LearningPathItem] = [
        LearningPathItem(
            id: UUID(),
            title: "First Day at the Office",
            category: "JOB HUNTING",
            subcategory: "HR Phone Screen",
            state: .completed(.good)
        ),
        LearningPathItem(
            id: UUID(),
            title: "First Day at the Office",
            category: "JOB HUNTING",
            subcategory: "HR Phone Screen",
            state: .completed(.medium)
        ),
        LearningPathItem(
            id: UUID(),
            title: "First Day at the Office",
            category: "JOB HUNTING",
            subcategory: "HR Phone Screen",
            state: .completed(.bad)
        ),
        LearningPathItem(
            id: UUID(),
            title: "First Day at the Office",
            category: "JOB HUNTING",
            subcategory: "HR Phone Screen",
            state: .current
        ),
        LearningPathItem(
            id: UUID(),
            title: "First Day at the Office",
            category: "JOB HUNTING",
            subcategory: "HR Phone Screen",
            state: .locked
        ),
        LearningPathItem(
            id: UUID(),
            title: "First Day at the Office",
            category: "JOB HUNTING",
            subcategory: "HR Phone Screen",
            state: .locked
        ),
    ]
}
