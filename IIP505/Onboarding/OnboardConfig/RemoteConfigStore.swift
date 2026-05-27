// EnglishTutor/Onboarding/RemoteConfigStore.swift
import Foundation
import FirebaseCore
import FirebaseRemoteConfig

/// Seam so tests can drive the fetch without a Firebase project.
protocol RemoteConfigFetcher {
    /// Returns the raw JSON string at Remote Config key `onboarding_active`,
    /// or an empty string if the key isn't set.
    func fetch() async throws -> String
}

enum FirebaseRemoteConfigFetcherError: Error {
    case firebaseNotConfigured
}

struct FirebaseRemoteConfigFetcher: RemoteConfigFetcher {
    let key: String

    init(key: String = "onboarding_active") { self.key = key }

    func fetch() async throws -> String {
        // `RemoteConfig.remoteConfig()` raises an Obj-C exception (FIRAppNotConfigured)
        // when `FirebaseApp.configure()` hasn't been called. Swift can't catch Obj-C
        // exceptions via try/catch, so we guard up front and throw a Swift error that
        // `RemoteConfigStore.load()`'s catch swallows into a bundled-fallback.
        guard FirebaseApp.app() != nil else {
            throw FirebaseRemoteConfigFetcherError.firebaseNotConfigured
        }
        let rc = RemoteConfig.remoteConfig()
        try await rc.fetchAndActivate()
        return rc[key].stringValue
    }
}

struct RemoteConfigStore: OnboardingConfigStore {
    let fetcher: RemoteConfigFetcher
    let fallback: OnboardingConfigStore

    init(fetcher: RemoteConfigFetcher = FirebaseRemoteConfigFetcher(),
         fallback: OnboardingConfigStore = BundledConfigStore()) {
        self.fetcher = fetcher
        self.fallback = fallback
    }

    func load() async throws -> OnboardingActiveConfig {
        do {
            let json = try await fetcher.fetch()
            guard !json.isEmpty else { return try await fallback.load() }
            let data = Data(json.utf8)
            return try JSONDecoder().decode(OnboardingActiveConfig.self, from: data)
        } catch {
            return try await fallback.load()
        }
    }
}
