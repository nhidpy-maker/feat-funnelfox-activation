import Foundation

@MainActor
@Observable
final class AppCoordinator: BaseViewModel {
    enum Stage {
        case splash
        case main
    }

    private(set) var stage: Stage = .splash

    func start() async {
        try? await Task.sleep(for: .seconds(1.5))
        stage = .main
    }
}
