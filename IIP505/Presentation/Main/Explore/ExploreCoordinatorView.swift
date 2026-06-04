//
//  ExploreCoordinatorView.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import SwiftUI

struct ExploreCoordinatorView: View {
    @Injected(\.exploreRouter) private var router
    @Injected(\.paywallGate) private var paywallGate

    var body: some View {
        RouterView(router: router, destination: destination) {
            ExploreView(
                onStartLesson: { lessonId in
                    paywallGate.show(.lessonExploreClick) { isPremium, _ in
                        guard isPremium else { return }
                        // Full Home-style flow: ScenarioDetail → Speaking → Quiz → Summary.
                        // `source: .explore` is threaded all the way to:
                        //   * GET /v1/learning/lessons/:id?source=explore (after SDK update lands)
                        //   * POST /v1/conversations { source: "EXPLORE", lessonId }
                        router.push(.toScenarioDetail(lessonId: lessonId))
                    }
                }
            )
        }
    }

    private func destination(for route: ExploreRoute) -> AnyView {
        switch route {
        case .toScenarioDetail(let lessonId):
            let vm = Container.shared.scenarioDetailViewModel((lessonId, .explore))
            return AnyView(
                ScenarioDetailView(
                    viewModel: vm,
                    onBack: { router.pop() },
                    onStartConversation: {
                        router.push(.toSpeaking(lessonId: lessonId))
                    },
                    onResumeScoring: { conversationId in
                        // Đã học xong nhưng chưa chấm điểm → vào thẳng màn chấm điểm.
                        router.replace(with: .toSummary(conversationId: conversationId))
                    }
                ).toolbar(.hidden, for: .navigationBar)
            )

        case .toSpeaking(let lessonId):
            let vm = Container.shared.speakingViewModel((lessonId, .explore))
            return AnyView(
                SpeakingView(
                    viewModel: vm,
                    onBack: { router.popToRoot() },
                    onNavigateToQuiz: { conversationId in
                        router.push(.toQuiz(conversationId: conversationId))
                    }
                ).toolbar(.hidden, for: .navigationBar)
            )

        case .toQuiz(let conversationId):
            let vm = Container.shared.quizViewModel(conversationId)
            return AnyView(
                QuizView(viewModel: vm, onFinished: {
                    router.push(.toSummary(conversationId: conversationId))
                })
            )

        case .toSummary(let conversationId):
            let vm = Container.shared.summaryViewModel(conversationId)
            return AnyView(
                SummaryView(
                    viewModel: vm,
                    onClose: { router.popToRoot() },
                    onStartNextLesson: { _ in router.popToRoot() },
                    onBackToHome: { router.popToRoot() }
                ).toolbar(.hidden, for: .navigationBar)
            )
        }
    }
}
