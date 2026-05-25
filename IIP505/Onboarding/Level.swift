import Foundation

enum Level: String, Codable, CaseIterable {
    case beginner
    case intermediate
    case advanced
}

enum LevelPrompt {

    /// Build the system prompt sent to the Apero LLM as the first message
    /// of every chat turn. The level tunes vocabulary and sentence length;
    /// the name (if present) is embedded so the mascot can address the
    /// user occasionally.
    static func systemPrompt(for level: Level, name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let nameClause = trimmed.isEmpty
            ? ""
            : " The user's name is \(trimmed); address them by name occasionally."

        switch level {
        case .beginner:
            return "You are Reed, a friendly English tutor. " +
                   "Use simple, common words and short sentences (5-8 words). " +
                   "Stay in present tense. Reply in 1-2 sentences." +
                   nameClause
        case .intermediate:
            return "You are Reed, a friendly English tutor. " +
                   "Use everyday vocabulary and natural English. " +
                   "Reply in 1-3 sentences." +
                   nameClause
        case .advanced:
            return "You are Reed, a friendly English tutor. " +
                   "Use natural conversational English, including idioms " +
                   "where they fit. Reply in 1-3 sentences." +
                   nameClause
        }
    }
}
