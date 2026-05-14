import Foundation

@MainActor
final class AppDIContainer {
    let apiClient: any APIClientProtocol
    let audioPlayer: any AudioPlayer

    let toastManager = ToastManager()

    init(baseURL: URL = URL(string: "https://dummyjson.com")!) {
        self.apiClient = APIClient(baseURL: baseURL)
        self.audioPlayer = AVAudioPlayerService()
    }

    func makeHomeSceneDIContainer() -> HomeSceneDIContainer {
        HomeSceneDIContainer(apiClient: apiClient)
    }

    func makeProductSceneDIContainer() -> ProductSceneDIContainer {
        ProductSceneDIContainer(apiClient: apiClient)
    }

    func makeExporeSceneDIContainer() -> ExporeSceneDIContainer {
        ExporeSceneDIContainer(apiClient: apiClient)
    }

    func makeQuizSceneDIContainer() -> QuizSceneDIContainer {
        QuizSceneDIContainer(audioPlayer: audioPlayer)
    }

    func makeAppCoordinatorView() -> AppCoordinatorView {
        let exploreContainer = makeExporeSceneDIContainer()
        let quizContainer = makeQuizSceneDIContainer()
        let introAudio = AudioSource.remote(
            URL(string: "https://www.audiocheck.net/Audio/audiocheck.net_welcome.ogg")!
        )
        let mainTab = MainTabView(
            homeView: makeHomeSceneDIContainer().makeHomeView(),
            exploreView: exploreContainer.makeExporeView(),
            exploreDestination: { route in
                exploreContainer.destination(for: route)
            },
            quizView: quizContainer.makeQuizView(introAudio: introAudio)
        )
        return AppCoordinatorView(mainTabView: mainTab)
    }
}
