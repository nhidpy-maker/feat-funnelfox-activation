import Foundation
import SwiftUI

@MainActor
final class AppDIContainer {
    let apiClient: any APIClientProtocol
    let audioPlayer: any AudioPlayer
    let toastManager = ToastManager()

    private lazy var aiSpeakingContainer = AISpeakingSceneDIContainer(
        apiClient: apiClient,
        audioPlayer: audioPlayer
    )

    init(baseURL: URL = URL(string: "https://dummyjson.com")!) {
        self.apiClient = APIClient(baseURL: baseURL)
        self.audioPlayer = AVAudioPlayerService()
    }

    // MARK: - Scene factories

    func makeHomeSceneDIContainer() -> HomeSceneDIContainer {
        HomeSceneDIContainer(
            apiClient: apiClient,
            aiSpeakingContainer: aiSpeakingContainer
        )
    }

    func makeProductSceneDIContainer() -> ProductSceneDIContainer {
        ProductSceneDIContainer(apiClient: apiClient)
    }

    func makeExporeSceneDIContainer() -> ExporeSceneDIContainer {
        ExporeSceneDIContainer(
            apiClient: apiClient,
            aiSpeakingContainer: aiSpeakingContainer
        )
    }

    func makeQuizSceneDIContainer() -> QuizSceneDIContainer {
        QuizSceneDIContainer(audioPlayer: audioPlayer)
    }

    func makeReportSceneDIContainer() -> ReportSceneDIContainer {
        ReportSceneDIContainer()
    }

    // MARK: - App-level modal destinations

    private func makePaywallView() -> some View {
        Text("Paywall (stub)")
    }

    func modalDestination(for modal: AppModal) -> AnyView {
        switch modal {
        case .paywall:
            return AnyView(makePaywallView())
        }
    }

    // MARK: - Composition root

    func makeAppCoordinatorView() -> AppCoordinatorView {
        let coordinator = AppCoordinator()

        let homeContainer = makeHomeSceneDIContainer()
        let exploreContainer = makeExporeSceneDIContainer()
        let reportContainer = makeReportSceneDIContainer()

        let mainTab = MainTabView(
            homeView: homeContainer.makeHomeView(),
            homeDestination: { homeContainer.destination(for: $0) },
            homeRouterBound: { homeContainer.router = $0 },
            exploreView: exploreContainer.makeExporeView(),
            exploreDestination: { exploreContainer.destination(for: $0) },
            exploreRouterBound: { exploreContainer.router = $0 },
            reportView: reportContainer.makeReportView(),
            reportDestination: { reportContainer.destination(for: $0) },
            reportRouterBound: { reportContainer.router = $0 }
        )

        return AppCoordinatorView(
            coordinator: coordinator,
            mainTabView: mainTab,
            modalDestination: { [weak self] modal in
                self?.modalDestination(for: modal) ?? AnyView(EmptyView())
            }
        )
    }
}
