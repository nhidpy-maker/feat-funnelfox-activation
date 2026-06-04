//
//  HomeCoordinatorView.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import SwiftUI
import os

struct HomeCoordinatorView: View {
    @Injected(\.homeRouter) private var router

    var body: some View {
        RouterView(router: router, destination: destination) {
            HomeView()
        }
    }

    private func destination(for route: HomeRoute) -> AnyView {
        switch route {
        case .toScenarioDetail(let id):
            let viewModel = Container.shared.scenarioDetailViewModel((id, .lp))
            return AnyView(
                ScenarioDetailView(
                    viewModel: viewModel,
                    onBack: {
                        router.pop()
                    },
                    onStartConversation: {
                        router.push(.toSpeaking(id: id))
                    },
                    onResumeScoring: { conversationId in
                        // Đã học xong nhưng chưa chấm điểm → thay stack bằng Summary để
                        // back/close quay về Home, không kẹt ở ScenarioDetail.
                        router.replace(with: .toSummary(conversationId: conversationId))
                    }
                ).toolbar(.hidden, for: .navigationBar)
            )

        case .toSpeaking(let id):
            AppLogger.app.info("Lesson id: \(id)")
            let viewModel = Container.shared.speakingViewModel((id, .lp))
            return AnyView(
                SpeakingView(
                    viewModel: viewModel,
                    onBack: {
                        router.popToRoot()
                    },
                    onNavigateToQuiz: { conversationId in
                        router.push(.toQuiz(conversationId: conversationId))
                    }
                ).toolbar(.hidden, for: .navigationBar)
            )
        case .toQuiz(let conversationId):
            let viewModel = Container.shared.quizViewModel(conversationId)
            return AnyView(
                QuizView(viewModel: viewModel, onFinished: {
                    router.push(.toSummary(conversationId: conversationId))
                })
            )
        case .toSummary(let conversationId):
            let viewModel = Container.shared.summaryViewModel(conversationId)
            return AnyView(
                SummaryView(
                    viewModel: viewModel,
                    onClose: { router.popToRoot() },
                    onStartNextLesson: { id in
                        // Thay cả stack bằng ScenarioDetail mới để back/close quay về Home,
                        // không lùi lại màn Summary cũ.
                        router.replace(with: .toScenarioDetail(id: id))
                    },
                    onBackToHome: { router.popToRoot() }
                )
                .toolbar(.hidden, for: .navigationBar)
            )
        }
    }
}
