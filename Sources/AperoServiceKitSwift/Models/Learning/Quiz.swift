import Foundation

/// Câu trả lời của user — polymorphic theo `QuizType`:
/// - `MCQ`: `.index(Int)` (0-based)
/// - `READ_ALOUD` / `SENTENCE_BUILD`: `.text(String)`
public enum UserAnswer: Sendable, Equatable {
    case index(Int)
    case text(String)
}

extension UserAnswer: Codable {
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let n = try? c.decode(Int.self) {
            self = .index(n)
        } else if let s = try? c.decode(String.self) {
            self = .text(s)
        } else {
            throw DecodingError.typeMismatch(
                UserAnswer.self,
                .init(codingPath: decoder.codingPath,
                      debugDescription: "UserAnswer must be Int (MCQ index) or String")
            )
        }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .index(let i): try c.encode(i)
        case .text(let s):  try c.encode(s)
        }
    }
}

/// Body `POST /learning/session/:convId/quiz-eval`.
public struct QuizEvalRequest: Codable, Sendable, Equatable {
    public let quizId: String
    public let userAnswer: UserAnswer

    public init(quizId: String, userAnswer: UserAnswer) {
        self.quizId = quizId
        self.userAnswer = userAnswer
    }

    private enum CodingKeys: String, CodingKey {
        case quizId = "quiz_id"
        case userAnswer = "user_answer"
    }
}

/// Response `POST /learning/session/:convId/quiz-eval`.
public struct QuizEvalResponse: Codable, Sendable, Equatable {
    public let quizId: String
    public let quizType: QuizType
    public let score: Double
    public let feedback: String?

    public init(quizId: String, quizType: QuizType, score: Double, feedback: String?) {
        self.quizId = quizId
        self.quizType = quizType
        self.score = score
        self.feedback = feedback
    }

    private enum CodingKeys: String, CodingKey {
        case quizId = "quiz_id"
        case quizType = "quiz_type"
        case score
        case feedback
    }
}

/// Loại timeout (gửi cho `POST /learning/session/:convId/timeout`).
public enum TimeoutType: String, Codable, Sendable {
    case lesson, quiz
}

/// Body `POST /learning/session/:convId/timeout`.
public struct TimeoutRequest: Codable, Sendable, Equatable {
    public let type: TimeoutType

    public init(type: TimeoutType) {
        self.type = type
    }
}

/// Response `POST /learning/session/:convId/timeout`.
public struct TimeoutResponse: Codable, Sendable, Equatable {
    public let selectedQuizIds: [String]

    public init(selectedQuizIds: [String]) {
        self.selectedQuizIds = selectedQuizIds
    }

    private enum CodingKeys: String, CodingKey {
        case selectedQuizIds = "selected_quiz_ids"
    }
}
