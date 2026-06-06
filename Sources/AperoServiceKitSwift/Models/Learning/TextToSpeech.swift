import Foundation

// MARK: - Text-to-Speech (§16)

/// Body của `POST /tts` — văn bản cần chuyển thành giọng nói.
public struct TTSRequest: Codable, Sendable, Equatable {
    /// Văn bản cần đọc.
    public let text: String

    public init(text: String) {
        self.text = text
    }
}

/// Response data của `POST /tts`.
public struct TTSResponse: Codable, Sendable, Equatable {
    /// URL HTTPS đầy đủ của file audio — dùng trực tiếp, không cần ghép CDN.
    public let audioUrl: String

    public init(audioUrl: String) {
        self.audioUrl = audioUrl
    }
}
