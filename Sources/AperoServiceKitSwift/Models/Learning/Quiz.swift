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

/// Body `POST /learning/session/:convId/quiz-eval` (API v2, camelCase keys).
public struct QuizEvalRequest: Codable, Sendable, Equatable {
    public let quizId: String
    public let userAnswer: UserAnswer

    public init(quizId: String, userAnswer: UserAnswer) {
        self.quizId = quizId
        self.userAnswer = userAnswer
    }
}

/// Response `POST /learning/session/:convId/quiz-eval` (API v2).
///
/// Khi `allQuizCompleted == true`, caller nên gọi `POST /score` để finalize lesson.
public struct QuizEvalResponse: Codable, Sendable, Equatable {
    public let quizId: String
    public let quizType: QuizType
    public let score: Double
    public let feedback: String?
    public let quizCompleted: Int
    public let quizTotal: Int
    public let allQuizCompleted: Bool

    public init(
        quizId: String,
        quizType: QuizType,
        score: Double,
        feedback: String?,
        quizCompleted: Int,
        quizTotal: Int,
        allQuizCompleted: Bool
    ) {
        self.quizId = quizId
        self.quizType = quizType
        self.score = score
        self.feedback = feedback
        self.quizCompleted = quizCompleted
        self.quizTotal = quizTotal
        self.allQuizCompleted = allQuizCompleted
    }
}
