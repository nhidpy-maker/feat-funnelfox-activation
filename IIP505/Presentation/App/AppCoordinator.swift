import Foundation

@MainActor
@Observable
final class AppCoordinator: BaseViewModel {
    enum Stage {
        case splash
        // case onboarding   // TODO: enable when onboarding module is built
        case main
    }

    private(set) var stage: Stage = .splash

    var sheet: AppModal?
    var cover: AppModal?

    // MARK: - Onboarding (deferred)
    // private let onboardingStore: any OnboardingResultStore
    //
    // init(onboardingStore: any OnboardingResultStore) {
    //     self.onboardingStore = onboardingStore
    // }
    //
    // func completeOnboarding(_ result: OnboardingResult) {
    //     onboardingStore.save(result)
    //     stage = .main
    // }

    func start() async {
        try? await Task.sleep(for: .seconds(1.5))
        // stage = onboardingStore.hasCompleted ? .main : .onboarding
        stage = .main
    }

    func present(_ modal: AppModal, as style: PresentationStyle = .cover) {
        switch style {
        case .sheet: sheet = modal
        case .cover: cover = modal
        }
    }

    func dismiss() {
        sheet = nil
        cover = nil
    }
}
