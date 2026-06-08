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

/// Nguồn tạo conversation — phân biệt flow Learning Path vs Explore.
///
/// Mặc định server hiểu là `LP` nếu field không gửi. Truyền `.explore` khi tạo
/// session từ tab Explore (§11) để backend ghi `ExploreCompletion` thay vì
/// `LessonScore`.
public enum ConversationSource: String, Codable, Sendable, Equatable {
    case lp      = "LP"
    case explore = "EXPLORE"
}

/// Body cho `POST /conversations`.
///
/// - `lessonId` bắt buộc.
/// - `source` / `title` optional — chỉ encode khi non-nil (dùng `encodeIfPresent`)
///   để không ghi đè default server-side.
public struct CreateConversationRequest: Encodable, Sendable, Equatable {
    public let lessonId: String
    public let source: ConversationSource?
    public let title: String?

    public init(
        lessonId: String,
        source: ConversationSource? = nil,
        title: String? = nil
    ) {
        self.lessonId = lessonId
        self.source = source
        self.title = title
    }

    private enum CodingKeys: String, CodingKey {
        case lessonId, source, title
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(lessonId, forKey: .lessonId)
        try c.encodeIfPresent(source, forKey: .source)
        try c.encodeIfPresent(title, forKey: .title)
    }
}

/// 1 message trong transcript của conversation. Trả bởi `GET /conversations/:id/messages`.
///
/// - `role`: `"user"` hoặc `"assistant"`.
/// - `audioUrl`: với user → S3 key từ presigned upload; với assistant → full HTTPS URL TTS.
///   `nil` khi message không có audio.
/// - `providerMessageId`: ID nội bộ của AI provider — caller mobile thường không cần.
public struct ConversationMessage: Codable, Sendable, Equatable {
    public let id: String
    public let role: String
    public let content: String?
    public let audioUrl: String?
    public let createdAt: String?
    public let providerMessageId: String?

    public init(
        id: String,
        role: String,
        content: String? = nil,
        audioUrl: String? = nil,
        createdAt: String? = nil,
        providerMessageId: String? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.audioUrl = audioUrl
        self.createdAt = createdAt
        self.providerMessageId = providerMessageId
    }
}

/// Page wrapper cho `GET /conversations/:id/messages`.
///
/// Server bao `data: { items, total, page, limit }`. SDK expose nguyên block để caller
/// biết tổng số message và cursor pagination.
public struct PaginatedMessages: Codable, Sendable, Equatable {
    public let items: [ConversationMessage]
    public let total: Int
    public let page: Int
    public let limit: Int

    public init(items: [ConversationMessage], total: Int, page: Int, limit: Int) {
        self.items = items
        self.total = total
        self.page = page
        self.limit = limit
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
///
/// `missionMomentTitle` là tiêu đề của mission moment — `String` khi `missionMoment == true`,
/// ngược lại `nil` (turn không phải mission moment). Bổ sung từ AI Core (changelog 2026-06-08).
///
/// Ở terminal `lesson_turn` (session-end variant), server chỉ gửi `isFinished` — các field
/// còn lại default `false`/`[]`/`nil` để client không phải nil-check.
public struct LessonTurnFlags: Codable, Sendable, Equatable {
    public let isFinished: Bool
    public let missionMoment: Bool
    /// Tiêu đề mission moment (`String` khi `missionMoment == true`, ngược lại `nil`).
    public let missionMomentTitle: String?
    public let justCompleted: [String]

    public init(
        isFinished: Bool,
        missionMoment: Bool = false,
        missionMomentTitle: String? = nil,
        justCompleted: [String] = []
    ) {
        self.isFinished = isFinished
        self.missionMoment = missionMoment
        self.missionMomentTitle = missionMomentTitle
        self.justCompleted = justCompleted
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isFinished = try c.decode(Bool.self, forKey: .isFinished)
        missionMoment = try c.decodeIfPresent(Bool.self, forKey: .missionMoment) ?? false
        missionMomentTitle = try c.decodeIfPresent(String.self, forKey: .missionMomentTitle)
        justCompleted = try c.decodeIfPresent([String].self, forKey: .justCompleted) ?? []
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

/// Payload của SSE event `lesson_turn`. JSON key camelCase theo API v2.
///
/// Có **2 variant** server gửi cùng `type: "lesson_turn"`:
/// - **Bot-turn thường**: đầy đủ `botText`, `npcLines`, `hint`, `progress`, `phase`, ...
/// - **Terminal turn** (session timeout/end): chỉ có `flags.isFinished=true`,
///   `selectedQuizIds`, `reason` — các field khác bị omit. Client nhận diện bằng
///   `flags.isFinished == true` và/hoặc `reason != nil`.
///
/// `displayMissions` là **array các mission ID cần hiển thị ở UI** (rỗng `[]` khi không show).
public struct LessonTurnPayload: Codable, Sendable, Equatable {
    public let botText: String?
    public let situation: String?
    public let npcLines: [NpcLine]
    public let correction: String?
    public let hint: String?
    public let displayMissions: [String]
    public let flags: LessonTurnFlags
    public let progress: LessonTurnProgress?
    public let selectedQuizIds: [String]
    public let phase: LessonTurnPhase?
    /// Lý do server kết thúc session ở terminal turn (vd: `"timeout"`). `nil` ở turn thường.
    public let reason: String?

    public init(
        botText: String?, situation: String?, npcLines: [NpcLine],
        correction: String?, hint: String?, displayMissions: [String],
        flags: LessonTurnFlags, progress: LessonTurnProgress?,
        selectedQuizIds: [String], phase: LessonTurnPhase?,
        reason: String? = nil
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
        self.reason = reason
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        botText = try c.decodeIfPresent(String.self, forKey: .botText)
        situation = try c.decodeIfPresent(String.self, forKey: .situation)
        npcLines = try c.decodeIfPresent([NpcLine].self, forKey: .npcLines) ?? []
        correction = try c.decodeIfPresent(String.self, forKey: .correction)
        hint = try c.decodeIfPresent(String.self, forKey: .hint)
        displayMissions = try c.decodeIfPresent([String].self, forKey: .displayMissions) ?? []
        flags = try c.decode(LessonTurnFlags.self, forKey: .flags)
        progress = try c.decodeIfPresent(LessonTurnProgress.self, forKey: .progress)
        selectedQuizIds = try c.decodeIfPresent([String].self, forKey: .selectedQuizIds) ?? []
        phase = try c.decodeIfPresent(LessonTurnPhase.self, forKey: .phase)
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
    }
}
