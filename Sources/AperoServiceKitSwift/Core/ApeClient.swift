import Foundation

/// Public entry point của AperoServiceKit SDK.
///
/// `ApeClient` compose 3 service: `auth`, `learning`, `upload` — share chung 1 `HTTPClient`
/// (cùng URLSession, TimestampManager, BackgroundUploader, ForegroundUploader).
///
/// ### Khởi tạo
/// ```swift
/// let config = ApeConfig(
///     appName: "MyApp",
///     baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!,
///     bundleId: "vn.apero.MyApp",
///     tokenRefresher: { refreshToken in
///         // Tự gọi /auth/refresh và trả token mới
///         let resp = try await refreshTokens(refreshToken: refreshToken)
///         return (accessToken: resp.accessToken, refreshToken: resp.refreshToken)
///     }
/// )
/// let client = ApeClient(config: config)
/// ```
///
/// ### Flow end-to-end
/// ```swift
/// // 1. Login
/// _ = try await client.auth.login(deviceId: deviceId)
///
/// // 2. Onboarding (lần đầu)
/// try await client.learning.onboarding(.init(currentCEFR: .A1, userName: "Minh"))
///
/// // 3. List + chọn lesson
/// let lessons = try await client.learning.listLessons()
/// let detail = try await client.learning.lessonDetail(id: lessons[0].id)
///
/// // 4. Create conversation + stream session
/// let convId = try await client.learning.createConversation(lessonId: detail.id)
/// for try await event in client.learning.streamSession(conversationId: convId) {
///     switch event { ... }
/// }
///
/// // 5. Quiz + score
/// _ = try await client.learning.quizEval(conversationId: convId, request: .init(...))
/// let score = try await client.learning.scoreLesson(conversationId: convId)
///
/// // 6. Upload audio (presigned URL)
/// let key = try await client.upload.uploadAudio(
///     data: audioData, fileName: "rec.mp3", contentType: "audio/mpeg"
/// )
/// ```
public final class ApeClient: @unchecked Sendable {

    private let http: HTTPClient

    /// Service `/auth/*` — login, refresh, me, logout.
    public let auth: AuthService
    /// Service `/learning/*` + `/conversations` — bao gồm streaming session.
    public let learning: LearningService
    /// Service `/upload/*` + flow presigned PUT lên S3.
    public let upload: UploadService

    public init(config: ApeConfig) {
        let http = HTTPClient(config: config)
        self.http = http
        self.auth = AuthService(http: http)
        self.learning = LearningService(http: http)
        self.upload = UploadService(http: http)

        // Pre-warm timestamp background nếu config có. Fire-and-forget.
        if config.timestampConfig != nil {
            Task.detached { [http] in
                await http.prewarmIfNeeded()
            }
        }
    }

    // MARK: - Timestamp helpers

    /// Force refresh timestamp từ server. No-op nếu `timestampConfig == nil`.
    /// Useful sau khi app từ background về foreground.
    public func refreshTimestamp() async {
        await http.timestampManager?.refresh()
    }

    /// Đọc timestamp đang cache (ms). Nil nếu `timestampConfig == nil`.
    public func currentTimestamp() async -> Int? {
        await http.timestampManager?.currentTimestamp()
    }

    // MARK: - AppDelegate hook (background upload)

    /// Gọi từ `application(_:handleEventsForBackgroundURLSession:completionHandler:)`.
    ///
    /// ```swift
    /// func application(_ application: UIApplication,
    ///                  handleEventsForBackgroundURLSession identifier: String,
    ///                  completionHandler: @escaping () -> Void) {
    ///     apeClient.handleBackgroundEvents(identifier: identifier, completionHandler: completionHandler)
    /// }
    /// ```
    public func handleBackgroundEvents(
        identifier: String,
        completionHandler: @escaping @Sendable () -> Void
    ) {
        http.backgroundUploader?.handleBackgroundEvents(
            identifier: identifier,
            completionHandler: completionHandler
        )
    }
}
