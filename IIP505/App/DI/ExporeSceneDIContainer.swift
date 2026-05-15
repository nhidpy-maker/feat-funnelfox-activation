import Foundation
import SwiftUI

@MainActor
final class ExporeSceneDIContainer {
    private let apiClient: any APIClientProtocol
    private let aiSpeakingContainer: AISpeakingSceneDIContainer

    weak var router: Router<ExploreRoute>?

    init(
        apiClient: any APIClientProtocol,
        aiSpeakingContainer: AISpeakingSceneDIContainer
    ) {
        self.apiClient = apiClient
        self.aiSpeakingContainer = aiSpeakingContainer
    }

    // MARK: - Data layer
    // Đang dùng FakeTopicRemoteDataSource để giả lập tầng network.
    // Khi có API thật, đổi sang implementation gọi `apiClient` ở đây là đủ;
    // ViewModel/UseCase/Repository không cần thay đổi.
    private func makeTopicRemoteDataSource() -> any TopicRemoteDataSource {
        FakeTopicRemoteDataSource()
    }

    private func makeTopicRepository() -> any TopicRepository {
        TopicRepositoryImpl(remoteDataSource: makeTopicRemoteDataSource())
    }

    private func makeGetTopicsUseCase() -> GetTopicsUseCase {
        GetTopicsUseCase(repository: makeTopicRepository())
    }

    // MARK: - Presentation layer

    private func makeExporeViewModel() -> ExporeViewModel {
        ExporeViewModel(getTopicsUseCase: makeGetTopicsUseCase())
    }

    func makeExporeView() -> ExporeView {
        ExporeView(viewModel: makeExporeViewModel())
    }

    private func makeDetailTopicViewModel(category: String, topicName: String) -> DetailTopicViewModel {
        DetailTopicViewModel(
            category: category,
            topicName: topicName,
            getTopicsUseCase: makeGetTopicsUseCase()
        )
    }

    func makeDetailTopicView(category: String, displayName: String) -> DetailTopicView {
        DetailTopicView(
            viewModel: makeDetailTopicViewModel(category: category, topicName: displayName)
        )
    }

    // MARK: - Routing

    func destination(for route: ExploreRoute) -> AnyView {
        switch route {
        case let .detailTopic(category, displayName):
            return AnyView(makeDetailTopicView(category: category, displayName: displayName))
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
        let flow = AISpeakingFlow.fromExplore()
        if let next = flow.nextStep(after: current) {
            router?.push(.learning(next))
        } else {
            router?.popToRoot()
        }
    }
}
