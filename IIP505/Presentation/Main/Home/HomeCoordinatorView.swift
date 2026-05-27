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
                    onTapNextLessonCard: { id in
                        router.push(.toScenarioDetail(id: id))
                    },
                    onStartNextLesson: { id in
                        router.push(.toSpeaking(id: id))
                    },
                    onBackToHome: { router.popToRoot() }
                )
                .toolbar(.hidden, for: .navigationBar)
            )
        }
    }
}
