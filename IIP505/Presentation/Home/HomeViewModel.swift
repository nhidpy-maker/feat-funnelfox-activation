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
    let state: LearningPathItemState
}

enum LearningPathItemState {
    case completed
    case upcoming
    case current
    case locked

    var circleColor: Color {
        switch self {
        case .completed: AppColor.LearningPath.completed
        case .upcoming:  AppColor.LearningPath.upcoming
        case .current:   AppColor.Brand.primary
        case .locked:    AppColor.LearningPath.locked
        }
    }

    var titleColor: Color {
        switch self {
        case .completed: AppColor.LearningPath.completed
        case .upcoming:  AppColor.LearningPath.upcoming
        case .current:   AppColor.Brand.primary
        case .locked:    AppColor.textTertiary
        }
    }

    var circleSize: CGFloat {
        switch self {
        case .current:   80
        case .upcoming:  80
        case .completed: 64
        case .locked:    64
        }
    }

    var shadowRadius: CGFloat {
        switch self {
        case .current:   16
        case .upcoming:  6
        case .completed: 0
        case .locked:    0
        }
    }
}

enum HomeTab {
    case home, explore, report
}

// MARK: - ViewModel

@MainActor
@Observable
class HomeViewModel: BaseViewModel {
    var streak: Int = 2
    var isPro: Bool = true
    var personalTarget: String = "I can join online discussions (Reddit, Discord, etc.) and express opinions clearly"
    var selectedTab: HomeTab = .home

    var learningPath: [LearningPathItem] = [
        LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Career",  state: .completed),
        LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Career",  state: .upcoming),
        LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .upcoming),
        LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .current),
        LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .locked),
        LearningPathItem(id: UUID(), title: "First Day at the Office", category: "Travel",  state: .locked),
    ]
}
