import Foundation

// MARK: - Login

public struct LoginRequest: Codable, Sendable, Equatable {
    public let deviceId: String

    public init(deviceId: String) {
        self.deviceId = deviceId
    }
}

public struct LoginResponse: Codable, Sendable, Equatable {
    public let accessToken: String
    public let refreshToken: String
    public let user: User

    public init(accessToken: String, refreshToken: String, user: User) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.user = user
    }
}

// MARK: - Refresh

public struct RefreshResponse: Codable, Sendable, Equatable {
    public let accessToken: String
    public let refreshToken: String

    public init(accessToken: String, refreshToken: String) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
}

// MARK: - Update Profile

/// Body cho `PATCH /auth/me`.
///
/// Tất cả field đều optional — chỉ field non-nil mới được serialize vào JSON
/// (dùng `encodeIfPresent`). Field bỏ qua sẽ giữ nguyên giá trị cũ ở server;
/// gửi `null` sẽ ghi đè thành null, đó là lý do SDK chủ đích **bỏ qua nil**
/// thay vì encode `null`.
///
/// `nativeLocale` chấp nhận một trong các ISO code do server hỗ trợ
/// (`vi`, `ja`, `ko`, `zh`, `en`, `th`, `pt`, `es`, `fr`, `de`, `hi`).
/// Giá trị không hợp lệ → server trả `400 ERR16`.
///
/// `email` là unique trên server; trùng → `409 ERR111`.
public struct UpdateProfileRequest: Encodable, Sendable, Equatable {
    public var displayName: String?
    public var avatar: String?
    public var nativeLocale: String?
    public var timezone: String?
    public var email: String?

    public init(
        displayName: String? = nil,
        avatar: String? = nil,
        nativeLocale: String? = nil,
        timezone: String? = nil,
        email: String? = nil
    ) {
        self.displayName = displayName
        self.avatar = avatar
        self.nativeLocale = nativeLocale
        self.timezone = timezone
        self.email = email
    }

    private enum CodingKeys: String, CodingKey {
        case displayName, avatar, nativeLocale, timezone, email
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(displayName, forKey: .displayName)
        try c.encodeIfPresent(avatar, forKey: .avatar)
        try c.encodeIfPresent(nativeLocale, forKey: .nativeLocale)
        try c.encodeIfPresent(timezone, forKey: .timezone)
        try c.encodeIfPresent(email, forKey: .email)
    }
}

// MARK: - User

/// User trả về từ `/auth/login` và `/auth/me`.
///
/// Hai endpoint share cùng type:
/// - `/auth/login` trả "thin" user — chỉ các field core (`id`, `deviceId`, ...).
/// - `/auth/me` trả "full" user — thêm `email`, `avatar`, `timezone`, `lwRequired`,
///   `weeklyLessonsCompleted`, `onboardingData`, `learningPath`, `pathVersion`,
///   `tokenVersion`, `updatedAt`, `deletedAt`. Các field này đều **optional** để
///   `/auth/login` response decode bình thường.
///
/// `overallScoreCache` và `metadata` server có trả nhưng shape chưa stable
/// (hiện luôn `null` ở payload mẫu) — SDK chủ đích **không model** để tránh
/// breaking change khi shape thay đổi. Caller cần dùng có thể đọc qua decoder
/// riêng từ raw response.
public struct User: Codable, Sendable, Equatable {
    public let id: String
    public let deviceId: String
    public let displayName: String?
    public let nativeLocale: String?
    public let targetLanguageId: String?
    public let currentLevelId: String?
    public let onboardingCompletedAt: String?
    public let isActive: Bool
    public let createdAt: String

    // MARK: Fields trả thêm bởi `/auth/me`

    /// Email user (nullable, có thể chưa set).
    public let email: String?
    /// URL avatar (nullable).
    public let avatar: String?
    /// IANA timezone (nullable, vd: `"Asia/Ho_Chi_Minh"`).
    public let timezone: String?
    /// Weekly lesson target — số lesson/tuần cần để đạt goal đúng deadline.
    /// Duplicate của `learningPath.lwRequired` ở top-level để widget "Target" đọc nhanh.
    public let lwRequired: Int?
    /// Số lesson đã hoàn thành trong tuần hiện tại (tính từ thứ Hai 00:00:00 UTC).
    /// Dùng cho widget "This week's target: X / lwRequired lessons".
    public let weeklyLessonsCompleted: Int?
    /// Snapshot input onboarding của user (raw payload đã submit ở `POST /learning/onboarding`).
    public let onboardingData: OnboardingData?
    /// Full learning path đã sinh cho user (path version hiện tại).
    public let learningPath: UserLearningPath?
    /// Số version của learning path — bump mỗi lần re-onboarding.
    public let pathVersion: Int?
    /// Số version của access token (server bump để invalidate token cũ).
    public let tokenVersion: Int?
    /// ISO 8601 timestamp lần update user record gần nhất.
    public let updatedAt: String?
    /// ISO 8601 timestamp khi user bị soft-delete; `nil` nếu chưa xoá.
    public let deletedAt: String?

    public init(
        id: String,
        deviceId: String,
        displayName: String?,
        nativeLocale: String?,
        targetLanguageId: String?,
        currentLevelId: String?,
        onboardingCompletedAt: String?,
        isActive: Bool,
        createdAt: String,
        email: String? = nil,
        avatar: String? = nil,
        timezone: String? = nil,
        lwRequired: Int? = nil,
        weeklyLessonsCompleted: Int? = nil,
        onboardingData: OnboardingData? = nil,
        learningPath: UserLearningPath? = nil,
        pathVersion: Int? = nil,
        tokenVersion: Int? = nil,
        updatedAt: String? = nil,
        deletedAt: String? = nil
    ) {
        self.id = id
        self.deviceId = deviceId
        self.displayName = displayName
        self.nativeLocale = nativeLocale
        self.targetLanguageId = targetLanguageId
        self.currentLevelId = currentLevelId
        self.onboardingCompletedAt = onboardingCompletedAt
        self.isActive = isActive
        self.createdAt = createdAt
        self.email = email
        self.avatar = avatar
        self.timezone = timezone
        self.lwRequired = lwRequired
        self.weeklyLessonsCompleted = weeklyLessonsCompleted
        self.onboardingData = onboardingData
        self.learningPath = learningPath
        self.pathVersion = pathVersion
        self.tokenVersion = tokenVersion
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}
