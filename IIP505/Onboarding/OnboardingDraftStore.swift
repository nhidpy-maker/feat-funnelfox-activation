import Foundation

final class OnboardingDraftStore {
    private let defaults: UserDefaults
    private let prefix = "onboarding.draft."

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(_ value: String, for fieldKey: String) {
        defaults.set(value, forKey: key(for: fieldKey))
    }

    func load(for fieldKey: String) -> String? {
        defaults.string(forKey: key(for: fieldKey))
    }

    func clear(_ fieldKey: String) {
        defaults.removeObject(forKey: key(for: fieldKey))
    }

    func clearAll() {
        for storeKey in defaults.dictionaryRepresentation().keys where storeKey.hasPrefix(prefix) {
            defaults.removeObject(forKey: storeKey)
        }
    }

    private func key(for fieldKey: String) -> String {
        prefix + fieldKey
    }
}
