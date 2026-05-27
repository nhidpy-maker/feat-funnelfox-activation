// EnglishTutor/Onboarding/OnboardingConfigStore.swift
import Foundation

protocol OnboardingConfigStore {
    func load() async throws -> OnboardingActiveConfig
}

enum OnboardingConfigStoreError: Error {
    case bundledResourceMissing
    case decodingFailed(Error)
}

struct BundledConfigStore: OnboardingConfigStore {
    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func load() async throws -> OnboardingActiveConfig {
        guard let url = bundle.url(forResource: "onboarding-default", withExtension: "json") else {
            throw OnboardingConfigStoreError.bundledResourceMissing
        }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(OnboardingActiveConfig.self, from: data)
        } catch {
            throw OnboardingConfigStoreError.decodingFailed(error)
        }
    }
}
