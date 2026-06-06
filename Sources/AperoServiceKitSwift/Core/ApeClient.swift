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
/// ### Flow end-to-end (API v2)
/// ```swift
/// // 1. Login
/// _ = try await client.auth.login(deviceId: deviceId)
///
/// // 2. Home screen
/// let dashboard = try await client.learning.dashboard()
/// let resume = try await client.learning.currentLesson()
///
/// // 3. Onboarding (lần đầu — khi `user.onboardingCompletedAt == nil`)
/// let path = try await client.learning.onboarding(
///     .init(currentCEFR: .A1, l1Language: .vi, targetLanguage: "en", userName: "Minh")
/// )
///
/// // 4. List + chọn lesson
/// let page = try await client.learning.listLessons(page: 1, limit: 10)
/// let detail = try await client.learning.lessonDetail(id: page.data[0].id)
///
/// // 5. Create conversation + stream session
/// let conv = try await client.learning.createConversation(lessonId: detail.id)
/// for try await event in client.learning.streamSession(conversationId: conv.id) {
///     switch event { ... }
/// }
///
/// // 6. Sau `stream_end.isFinished == true`: re-fetch lesson detail để lấy quiz list,
/// // hoặc dùng `quizList(conversationId:)`. Gọi `quizDetail` để start per-quiz timer.
/// let quizzes = try await client.learning.quizList(conversationId: conv.id)
/// for quiz in quizzes {
///     _ = try await client.learning.quizDetail(conversationId: conv.id, quizId: quiz.id)
///     let res = try await client.learning.quizEval(
///         conversationId: conv.id,
///         request: .init(quizId: quiz.id, userAnswer: .index(1))
///     )
///     if res.allQuizCompleted { break }
/// }
///
/// // 7. Finalize
/// let score = try await client.learning.scoreLesson(conversationId: conv.id)
///
/// // 8. Upload audio (presigned URL)
/// let path = try await client.upload.uploadAudio(
///     data: audioData, fileName: "rec.mp3", contentType: "audio/mpeg"
/// )
///
/// // 9. (Settings) Activate Email — định danh gói đã mua trên funnel FunnelFox/Stripe (§13)
/// let result = try await client.subscriptions.stripeRegister(email: email)
/// if result.isIdentified {
///     // synced thành công → bật UI Pro (xác nhận thêm qua subscriptions.current() nếu cần)
///     let sub = try await client.subscriptions.current()
///     showPro(sub.isActive)
/// } else {
///     // chưa nhận diện được → lưu email vào profile, thử lại sau
///     _ = try await client.auth.updateProfile(.init(email: email))
/// }
/// ```
public final class ApeClient: @unchecked Sendable {

    private let http: HTTPClient

    /// Service `/auth/*` — login, refresh, me, logout.
    public let auth: AuthService
    /// Service `/learning/*` + `/conversations` — bao gồm streaming session.
    public let learning: LearningService
    /// Service `/upload/*` + flow presigned PUT lên S3.
    public let upload: UploadService
    /// Service `/explore/*` — list contexts/topics/scenarios + reset progress.
    public let explore: ExploreService
    /// Service `/subscriptions/*` — định danh email FunnelFox/Stripe (§13) + trạng thái gói (§15).
    public let subscriptions: SubscriptionService

    public init(config: ApeConfig) {
        let http = HTTPClient(config: config)
        self.http = http
        self.auth = AuthService(http: http)
        self.learning = LearningService(http: http)
        self.upload = UploadService(http: http)
        self.explore = ExploreService(http: http)
        self.subscriptions = SubscriptionService(http: http)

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

    /// Gọi `GET /api/timestamp` (spec §9.5) và trả `ServerTimestamp` (epoch ms + ISO string).
    /// Request này **không** kèm auth/signature header.
    ///
    /// Side effect: cập nhật cache trong `TimestampManager` — request sau đó sẽ dùng giá trị mới.
    /// - Throws: `ApeError.invalidURL` nếu `timestampConfig == nil`; `.transport` / `.server` nếu fetch fail.
    public func serverTimestamp() async throws -> ServerTimestamp {
        guard let mgr = http.timestampManager else {
            throw ApeError.invalidURL
        }
        return try await mgr.fetchServerTimestamp()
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
