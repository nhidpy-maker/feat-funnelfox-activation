// EnglishTutor/Onboarding/OnboardingUserProfile.swift
import Foundation
import Observation

@Observable
final class OnboardingUserProfile {
    private static let key = "onboarding.profile.answers.v1"
    private let defaults: UserDefaults
    private var answers: [String: AnswerValue]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key),
           let map = try? JSONDecoder().decode([String: AnswerValue].self, from: data) {
            self.answers = map
        } else {
            self.answers = [:]
        }
    }

    func set(_ value: AnswerValue, for key: String) {
        answers[key] = value
        persist()
    }

    func remove(for key: String) {
        guard answers.removeValue(forKey: key) != nil else { return }
        persist()
    }

    func answer(for key: String) -> AnswerValue? {
        answers[key]
    }

    func displayString(for key: String) -> String {
        answers[key]?.displayString ?? ""
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(answers) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
