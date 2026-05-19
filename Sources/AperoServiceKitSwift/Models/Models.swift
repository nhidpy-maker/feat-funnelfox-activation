import Foundation

/// Một model entry từ endpoint `GET /models`.
public struct ModelInfo: Codable, Sendable, Equatable {
    public let id: String
    public let object: String?
    public let created: Int?
    public let ownedBy: String?

    enum CodingKeys: String, CodingKey {
        case id, object, created
        case ownedBy = "owned_by"
    }
}

/// Response wrapper cho `GET /models` (OpenAI-compatible: `{"data": [...]}`).
public struct ModelsResponse: Codable, Sendable {
    public let data: [ModelInfo]
    public let object: String?
}
