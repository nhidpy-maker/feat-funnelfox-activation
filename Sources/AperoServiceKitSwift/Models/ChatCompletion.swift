import Foundation

// MARK: - Request

/// Request body cho `POST /chat/completions`.
public struct ChatCompletionRequest: Codable, Sendable {
    public let model: String
    public let messages: [ChatMessage]
    public let temperature: Double?
    public let topP: Double?
    public let maxTokens: Int?
    public let stream: Bool
    public let stop: [String]?

    enum CodingKeys: String, CodingKey {
        case model, messages, temperature, stream, stop
        case topP = "top_p"
        case maxTokens = "max_tokens"
    }

    public init(
        model: String,
        messages: [ChatMessage],
        temperature: Double? = nil,
        topP: Double? = nil,
        maxTokens: Int? = nil,
        stream: Bool = false,
        stop: [String]? = nil
    ) {
        self.model = model
        self.messages = messages
        self.temperature = temperature
        self.topP = topP
        self.maxTokens = maxTokens
        self.stream = stream
        self.stop = stop
    }
}

// MARK: - Streaming Response (chunk)

/// Một chunk trong SSE stream. Field `delta.content` chứa text mới.
public struct ChatCompletionChunk: Codable, Sendable {
    public let id: String?
    public let object: String?
    public let created: Int?
    public let model: String?
    public let choices: [Choice]

    public struct Choice: Codable, Sendable {
        public let index: Int
        public let delta: Delta
        public let finishReason: String?

        enum CodingKeys: String, CodingKey {
            case index, delta
            case finishReason = "finish_reason"
        }
    }

    public struct Delta: Codable, Sendable {
        public let role: ChatRole?
        public let content: String?
    }
}

// MARK: - Non-stream Response

/// Response cho non-streaming chat completion (giữ sẵn để mở rộng sau).
public struct ChatCompletionResponse: Codable, Sendable {
    public let id: String
    public let object: String
    public let created: Int
    public let model: String
    public let choices: [Choice]
    public let usage: Usage?

    public struct Choice: Codable, Sendable {
        public let index: Int
        public let message: ChatMessage
        public let finishReason: String?

        enum CodingKeys: String, CodingKey {
            case index, message
            case finishReason = "finish_reason"
        }
    }

    public struct Usage: Codable, Sendable {
        public let promptTokens: Int
        public let completionTokens: Int
        public let totalTokens: Int

        enum CodingKeys: String, CodingKey {
            case promptTokens = "prompt_tokens"
            case completionTokens = "completion_tokens"
            case totalTokens = "total_tokens"
        }
    }
}
