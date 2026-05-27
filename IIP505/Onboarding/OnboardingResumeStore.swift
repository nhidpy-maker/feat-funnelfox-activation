import Foundation

struct OnboardingResumeState: Codable, Equatable {
    let flowId: String
    let screenId: String
    let screenIndex: Int
}

final class OnboardingResumeStore {
    private let defaults: UserDefaults
    private let key = "onboarding.resume.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(_ state: OnboardingResumeState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }

    func load() -> OnboardingResumeState? {
        guard let data = defaults.data(forKey: key),
              let state = try? JSONDecoder().decode(OnboardingResumeState.self, from: data)
        else { return nil }
        return state
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}
