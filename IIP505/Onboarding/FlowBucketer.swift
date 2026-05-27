// EnglishTutor/Onboarding/FlowBucketer.swift
import Foundation
import CryptoKit

struct FlowAssignment: Equatable {
    let flowId: String
    let isSticky: Bool
}

struct FlowBucketer {
    private struct Sticky: Codable {
        let flowIdsKey: String
        let chosenFlowId: String
        let bucketedAt: String
    }

    private static let key = "onboarding.bucketing.sticky.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func assign(config: OnboardingActiveConfig, anonId: String) -> FlowAssignment {
        if anonId.isEmpty {
            return FlowAssignment(flowId: config.fallbackFlowId, isSticky: false)
        }
        let flowIdsKey = config.flows.map { $0.flowId }.joined(separator: "|")

        if let data = defaults.data(forKey: Self.key),
           let sticky = try? JSONDecoder().decode(Sticky.self, from: data),
           sticky.flowIdsKey == flowIdsKey,
           config.flows.contains(where: { $0.flowId == sticky.chosenFlowId }) {
            return FlowAssignment(flowId: sticky.chosenFlowId, isSticky: true)
        }

        let bucket = Self.hashedBucket(anonId: anonId, flowIdsKey: flowIdsKey)
        let chosen = Self.pick(flows: config.flows, bucket: bucket, fallback: config.fallbackFlowId)

        let sticky = Sticky(
            flowIdsKey: flowIdsKey,
            chosenFlowId: chosen,
            bucketedAt: ISO8601DateFormatter().string(from: Date())
        )
        if let data = try? JSONEncoder().encode(sticky) {
            defaults.set(data, forKey: Self.key)
        }
        return FlowAssignment(flowId: chosen, isSticky: false)
    }

    private static func hashedBucket(anonId: String, flowIdsKey: String) -> Int {
        let input = "\(anonId):\(flowIdsKey)"
        let digest = SHA256.hash(data: Data(input.utf8))
        let bytes = Array(digest.prefix(4))
        let raw = (UInt32(bytes[0]) << 24) | (UInt32(bytes[1]) << 16) | (UInt32(bytes[2]) << 8) | UInt32(bytes[3])
        return Int(raw % 100)
    }

    private static func pick(flows: [FlowEntry], bucket: Int, fallback: String) -> String {
        var cumulative = 0
        for f in flows {
            cumulative += f.weight
            if bucket < cumulative { return f.flowId }
        }
        return flows.last?.flowId ?? fallback
    }
}
