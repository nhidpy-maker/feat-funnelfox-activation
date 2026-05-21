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

/// Response `POST /conversations` (HTTP 201 ở v2).
///
/// SDK expose `id` để dùng làm `conversationId`; các field còn lại giữ để caller
/// có thể tận dụng (vd: `providerThreadId` để debug, `createdAt`/`updatedAt` để cache).
public struct CreateConversationResponse: Codable, Sendable, Equatable {
    public let id: String
    public let title: String?
    public let lessonId: String?
    public let providerThreadId: String?
    public let userId: String?
    public let createdAt: String?
    public let updatedAt: String?

    public init(
        id: String,
        title: String? = nil,
        lessonId: String? = nil,
        providerThreadId: String? = nil,
        userId: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) {
        self.id = id
        self.title = title
        self.lessonId = lessonId
        self.providerThreadId = providerThreadId
        self.userId = userId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// MARK: - SSE: lesson_turn payload

/// Cờ trong `LessonTurnPayload.flags`. JSON key đã camelCase ở v2.
///
/// `justCompleted` là **array các mission ID vừa hoàn thành ở turn này** (rỗng `[]` khi
/// chưa có mission nào complete). Trước đây docs ghi là `Bool` nhưng server thực tế trả array.
public struct LessonTurnFlags: Codable, Sendable, Equatable {
    public let isFinished: Bool
    public let missionMoment: Bool
    public let justCompleted: [String]

    public init(isFinished: Bool, missionMoment: Bool, justCompleted: [String]) {
        self.isFinished = isFinished
        self.missionMoment = missionMoment
        self.justCompleted = justCompleted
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

/// Phase hiện tại của session — hiện tại chỉ có `"lesson"`. Optional vì server có thể omit.
public typealias LessonTurnPhase = String

/// 1 dòng diễn xuất NPC trong `LessonTurnPayload.npcLines`.
///
/// Mô tả cách NPC nên thể hiện (cảm xúc, hành động hình thể, nhịp nói, từ nhấn mạnh) —
/// dùng để render animation/avatar trong UI. Server có thể thêm field mới nên giữ tất cả optional.
public struct NpcLine: Codable, Sendable, Equatable {
    public let emotion: String?
    public let action: String?
    public let pace: String?
    public let emphasis: [String]?

    public init(emotion: String?, action: String?, pace: String?, emphasis: [String]?) {
        self.emotion = emotion
        self.action = action
        self.pace = pace
        self.emphasis = emphasis
    }
}

/// Payload của SSE event `lesson_turn` (AI turn fully complete).
/// JSON key camelCase theo API v2.
///
/// `displayMissions` là **array các mission ID cần hiển thị ở UI** (rỗng `[]` khi không show).
/// Trước đây docs ghi `Bool` nhưng server thực tế trả array.
public struct LessonTurnPayload: Codable, Sendable, Equatable {
    public let botText: String
    public let situation: String?
    public let npcLines: [NpcLine]
    public let correction: String?
    public let hint: String?
    public let displayMissions: [String]
    public let flags: LessonTurnFlags
    public let progress: LessonTurnProgress
    public let selectedQuizIds: [String]
    public let phase: LessonTurnPhase?

    public init(
        botText: String, situation: String?, npcLines: [NpcLine],
        correction: String?, hint: String?, displayMissions: [String],
        flags: LessonTurnFlags, progress: LessonTurnProgress,
        selectedQuizIds: [String], phase: LessonTurnPhase?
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
}
