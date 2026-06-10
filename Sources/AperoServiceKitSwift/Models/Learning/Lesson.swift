import Foundation

/// Trạng thái 1 lesson đối với user hiện tại.
public enum LessonStatus: String, Codable, Sendable {
    case available = "AVAILABLE"
    case locked = "LOCKED"
    case completed = "COMPLETED"
    case upcoming = "UPCOMING"
}

/// Mission con trong lesson.
public struct Mission: Codable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let intro: String?
    public let introAudioUrl: String?
    public let order: Int?

    public init(
        id: String,
        title: String,
        intro: String?,
        introAudioUrl: String? = nil,
        order: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.intro = intro
        self.introAudioUrl = introAudioUrl
        self.order = order
    }
}

/// Tham chiếu scenario (gắn vào lesson).
public struct Scenario: Codable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let description: String?
    /// URL audio TTS cho `description` (§5.3). Sinh đồng bộ ở lần gọi lesson-detail
    /// đầu tiên, cache trên Scenario row (nội dung dùng chung — mọi user/lesson cùng URL).
    /// `nil` nếu chưa sinh hoặc `description == nil`. Xử lý như các field audio khác.
    public let descriptionAudioUrl: String?
    public let backgroundImg: String?

    public init(
        id: String,
        title: String,
        description: String? = nil,
        descriptionAudioUrl: String? = nil,
        backgroundImg: String? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.descriptionAudioUrl = descriptionAudioUrl
        self.backgroundImg = backgroundImg
    }
}

/// Reference object {id, name} dùng cho context/topic.
public struct NamedRef: Codable, Sendable, Equatable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// Score summary đính kèm lesson trong danh sách (nếu `status == COMPLETED`).
public struct LessonLastScore: Codable, Sendable, Equatable {
    public let overallScore: Int
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int
    public let topTip: String?

    public init(
        overallScore: Int,
        d1Pronunciation: Int, d2Fluency: Int, d3Grammar: Int,
        d4Vocabulary: Int, d5Task: Int, d6Register: Int,
        topTip: String?
    ) {
        self.overallScore = overallScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.topTip = topTip
    }
}

/// Checkpoint (huy hiệu cột mốc) gắn vào 1 lesson trong danh sách §5.2.
/// Chỉ xuất hiện trên lesson `COMPLETED` đã đạt cột mốc; `null` nếu chưa.
/// Khác với `OnboardingCheckpoint` (§5.1) — bản này không có `atLesson`.
public struct LessonCheckpoint: Codable, Sendable, Equatable {
    /// `pathProgress` | `quality` | `perDim` (giữ String để forward-compatible
    /// khi backend thêm loại mới — đồng nhất với `OnboardingCheckpoint.type`).
    public let type: String
    public let message: String
    /// Số thứ tự cột mốc (hiển "CHECKPOINT 0X" trên overlay ăn mừng §Home v2). `nil` nếu backend chưa gửi.
    public let no: Int?
    /// Cờ "mới đạt" do **engine learning-path (BE) set đúng 1 lần** cho mỗi checkpoint.
    /// Client đọc để bật overlay ăn mừng; KHÔNG tự dedup / mark-seen. Mặc định `false` khi vắng field.
    public let justAchieved: Bool

    public init(type: String, message: String, no: Int? = nil, justAchieved: Bool = false) {
        self.type = type
        self.message = message
        self.no = no
        self.justAchieved = justAchieved
    }

    private enum CodingKeys: String, CodingKey {
        case type, message, no, justAchieved
    }

    /// Decode thủ công để `no`/`justAchieved` vắng trong payload cũ không làm fail toàn bộ
    /// danh sách lesson (forward-compatible khi BE chưa ship 2 field này).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = try c.decode(String.self, forKey: .type)
        message = try c.decode(String.self, forKey: .message)
        no = try c.decodeIfPresent(Int.self, forKey: .no)
        justAchieved = try c.decodeIfPresent(Bool.self, forKey: .justAchieved) ?? false
    }
}

/// Item trong response `GET /learning/lessons`.
public struct Lesson: Codable, Sendable, Equatable {
    public let id: String
    public let lessonRef: String
    public let missions: [Mission]
    public let status: LessonStatus
    public let unlockedAt: String?
    public let completedAt: String?
    public let lastScore: LessonLastScore?
    public let scenario: Scenario
    public let context: NamedRef
    public let topic: NamedRef
    public let checkpoint: LessonCheckpoint?

    public init(
        id: String,
        lessonRef: String,
        missions: [Mission],
        status: LessonStatus,
        unlockedAt: String?,
        completedAt: String?,
        lastScore: LessonLastScore?,
        scenario: Scenario,
        context: NamedRef,
        topic: NamedRef,
        checkpoint: LessonCheckpoint? = nil
    ) {
        self.id = id
        self.lessonRef = lessonRef
        self.missions = missions
        self.status = status
        self.unlockedAt = unlockedAt
        self.completedAt = completedAt
        self.lastScore = lastScore
        self.scenario = scenario
        self.context = context
        self.topic = topic
        self.checkpoint = checkpoint
    }
}
