import Foundation
import FirebaseCore
import FirebaseRemoteConfig

protocol FinalizeConfigStore: Sendable {
    func load() async throws -> FinalizeFlowConfig
}

enum FinalizeConfigStoreError: Error {
    case bundledResourceMissing
    case decodingFailed(Error)
    case firebaseNotConfigured
}

struct BundledFinalizeConfigStore: FinalizeConfigStore {
    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func load() async throws -> FinalizeFlowConfig {
        guard let url = bundle.url(forResource: "onboarding-finalize-default", withExtension: "json") else {
            throw FinalizeConfigStoreError.bundledResourceMissing
        }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(FinalizeFlowConfig.self, from: data)
        } catch {
            throw FinalizeConfigStoreError.decodingFailed(error)
        }
    }
}

struct RemoteFinalizeConfigStore: FinalizeConfigStore {
    let key: String
    let fallback: FinalizeConfigStore

    init(key: String = "onboarding_sum_loading_lp_active",
         fallback: FinalizeConfigStore = BundledFinalizeConfigStore()) {
        self.key = key
        self.fallback = fallback
    }

    func load() async throws -> FinalizeFlowConfig {
        do {
            guard FirebaseApp.app() != nil else {
                throw FinalizeConfigStoreError.firebaseNotConfigured
            }
            let rc = RemoteConfig.remoteConfig()
            try await rc.fetchAndActivate()
            let json = rc[key].stringValue
            guard !json.isEmpty else { return try await fallback.load() }
            let data = Data(json.utf8)
            return try JSONDecoder().decode(FinalizeFlowConfig.self, from: data)
        } catch {
            return try await fallback.load()
        }
    }
}
