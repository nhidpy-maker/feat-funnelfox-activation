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
            let viewModel = Container.shared.scenarioDetailViewModel(id)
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
            let viewModel = Container.shared.speakingViewModel(id)
            return AnyView(
                SpeakingView(
                    viewModel: viewModel,
                    onBack: {
                        router.pop()
                    },
                    onNavigateToQuiz: {
                        router.push(.toQuiz)
                    }
                ).toolbar(.hidden, for: .navigationBar)
            )
        case .toQuiz:
            let viewModel = Container.shared.quizViewModel(nil)
            return AnyView(
                QuizView(viewModel: viewModel, onFinished: {
                    router.push(.toSummary)
                })
            )
        case .toSummary:
            let viewModel = Container.shared.summaryViewModel()
            return AnyView(
                SummaryView(viewModel: viewModel, onClose: {
                    router.popToRoot()
                })
                .toolbar(.hidden, for: .navigationBar)
            )
        }
    }
}
