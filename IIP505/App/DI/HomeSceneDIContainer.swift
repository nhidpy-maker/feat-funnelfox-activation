import Foundation
import SwiftUI

@MainActor
final class HomeSceneDIContainer {
    private let apiClient: any APIClientProtocol
    private let aiSpeakingContainer: AISpeakingSceneDIContainer

    /// Captured by RouterView's onCreate once the tab mounts.
    weak var router: Router<HomeRoute>?

    init(
        apiClient: any APIClientProtocol,
        aiSpeakingContainer: AISpeakingSceneDIContainer
    ) {
        self.apiClient = apiClient
        self.aiSpeakingContainer = aiSpeakingContainer
    }

    func makeHomeView() -> HomeView { HomeView() }

    func destination(for route: HomeRoute) -> AnyView {
        switch route {
        case let .learning(step):
            return aiSpeakingContainer.makeView(
                for: step,
                navigation: makeLearningNavigation(currentStep: step)
            )
        }
    }

    private func makeLearningNavigation(currentStep: AISpeakingRoute) -> LearningNavigation {
        LearningNavigation(
            goBack:       { [weak self] in self?.router?.pop() },
            goBackToRoot: { [weak self] in self?.router?.popToRoot() },
            advance:      { [weak self] in self?.advanceLearning(from: currentStep) },
            jumpTo:       { [weak self] step in
                self?.router?.path = [.learning(step)]
            }
        )
    }

    private func advanceLearning(from current: AISpeakingRoute) {
        let flow = AISpeakingFlow.fromHome()
        if let next = flow.nextStep(after: current) {
            router?.push(.learning(next))
        } else {
            router?.popToRoot()
        }
    }
}
