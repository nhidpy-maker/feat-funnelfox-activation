import Foundation

/// Body cho `POST /learning/session/:convId`.
/// - Turn đầu (opening): cả 2 field nil → server gửi greeting.
/// - User reply: chỉ `message`.
/// - Reply có audio: cả `message` + `audioUrl` (key từ presigned upload).
public struct SessionTurnRequest: Codable, Sendable, Equatable {
    public let message: String?
    public let audioUrl: String?

    public init(message: String? = nil, audioUrl: String? = nil) {
        self.message = message
        self.audioUrl = audioUrl
    }
}

/// Body cho `POST /conversations`. Chỉ cần `lessonId`.
public struct CreateConversationRequest: Codable, Sendable, Equatable {
    public let lessonId: String

    public init(lessonId: String) {
        self.lessonId = lessonId
    }
}

/// Response `POST /conversations`. SDK chỉ expose `id`.
public struct CreateConversationResponse: Codable, Sendable, Equatable {
    public let id: String

    public init(id: String) {
        self.id = id
    }
}

// MARK: - SSE: lesson_turn payload

/// Cờ trong `LessonTurnPayload.flags`.
public struct LessonTurnFlags: Codable, Sendable, Equatable {
    public let isFinished: Bool
    public let missionMoment: Bool
    public let justCompleted: Bool

    public init(isFinished: Bool, missionMoment: Bool, justCompleted: Bool) {
        self.isFinished = isFinished
        self.missionMoment = missionMoment
        self.justCompleted = justCompleted
    }

    private enum CodingKeys: String, CodingKey {
        case isFinished = "is_finished"
        case missionMoment = "mission_moment"
        case justCompleted = "just_completed"
    }
}

/// Tiến độ mission trong `LessonTurnPayload.progress`.
public struct LessonTurnProgress: Codable, Sendable, Equatable {
    public let completed: Int
    public let total: Int

    public init(completed: Int, total: Int) {
        self.completed = completed
        self.total = total
    }
}

/// Phase hiện tại của session — hiện tại chỉ có `"lesson"`.
public typealias LessonTurnPhase = String

/// Payload của SSE event `lesson_turn` (AI turn fully complete).
public struct LessonTurnPayload: Codable, Sendable, Equatable {
    public let botText: String
    public let situation: String?
    public let npcLines: [String]
    public let correction: String?
    public let hint: String?
    public let displayMissions: Bool
    public let flags: LessonTurnFlags
    public let progress: LessonTurnProgress
    public let selectedQuizIds: [String]
    public let phase: LessonTurnPhase

    public init(
        botText: String, situation: String?, npcLines: [String],
        correction: String?, hint: String?, displayMissions: Bool,
        flags: LessonTurnFlags, progress: LessonTurnProgress,
        selectedQuizIds: [String], phase: LessonTurnPhase
    ) {
        self.botText = botText
        self.situation = situation
        self.npcLines = npcLines
        self.correction = correction
        self.hint = hint
        self.displayMissions = displayMissions
        self.flags = flags
        self.progress = progress
        self.selectedQuizIds = selectedQuizIds
        self.phase = phase
    }

    private enum CodingKeys: String, CodingKey {
        case botText = "bot_text"
        case situation
        case npcLines = "npc_lines"
        case correction
        case hint
        case displayMissions = "display_missions"
        case flags
        case progress
        case selectedQuizIds = "selected_quiz_ids"
        case phase
    }
}
