import Foundation
import SwiftUI

final class ExporeSceneDIContainer {
    private let apiClient: any APIClientProtocol

    init(apiClient: any APIClientProtocol) {
        self.apiClient = apiClient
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

    @MainActor
    private func makeExporeViewModel() -> ExporeViewModel {
        ExporeViewModel(getTopicsUseCase: makeGetTopicsUseCase())
    }

    @MainActor
    func makeExporeView() -> ExporeView {
        ExporeView(viewModel: makeExporeViewModel())
    }

    @MainActor
    private func makeDetailTopicViewModel(category: String, topicName: String) -> DetailTopicViewModel {
        DetailTopicViewModel(
            category: category,
            topicName: topicName,
            getTopicsUseCase: makeGetTopicsUseCase()
        )
    }

    @MainActor
    func makeDetailTopicView(category: String, displayName: String) -> DetailTopicView {
        DetailTopicView(
            viewModel: makeDetailTopicViewModel(category: category, topicName: displayName)
        )
    }

    @MainActor
    func destination(for route: AppRoute) -> AnyView {
        switch route {
        case let .detailTopic(category, displayName):
            return AnyView(makeDetailTopicView(category: category, displayName: displayName))
        }
    }
}
