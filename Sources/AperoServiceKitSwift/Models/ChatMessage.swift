import Foundation

/// Role của một message trong cuộc hội thoại.
public enum ChatRole: String, Codable, Sendable {
    case system
    case user
    case assistant
    case tool
}

/// Một message trong cuộc hội thoại.
public struct ChatMessage: Codable, Sendable, Equatable {
    public let role: ChatRole
    public let content: String
    public let name: String?

    public init(role: ChatRole, content: String, name: String? = nil) {
        self.role = role
        self.content = content
        self.name = name
    }

    public static func system(_ content: String) -> ChatMessage {
        .init(role: .system, content: content)
    }

    public static func user(_ content: String) -> ChatMessage {
        .init(role: .user, content: content)
    }

    public static func assistant(_ content: String) -> ChatMessage {
        .init(role: .assistant, content: content)
    }
}
