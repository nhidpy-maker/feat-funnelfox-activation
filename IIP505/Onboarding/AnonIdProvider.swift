// EnglishTutor/Onboarding/AnonIdProvider.swift
import Foundation

struct AnonIdProvider {
    private static let key = "onboarding.anonId"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.string(forKey: Self.key) == nil {
            defaults.set(UUID().uuidString, forKey: Self.key)
        }
    }

    var anonId: String {
        defaults.string(forKey: Self.key) ?? ""
    }
}
