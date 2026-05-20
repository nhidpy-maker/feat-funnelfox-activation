# AperoServiceKitSwift — Hướng dẫn end-to-end

Tài liệu này đi qua **một phiên học hoàn chỉnh** trên Apero Learning API: login → onboarding → list lesson → stream session SSE → quiz → score → upload audio. Mục đích là demo cách cấu hình `ApeClient`, đặt các closure, xử lý error, cũng như tổ chức code phía app.

> Đối tượng: developer iOS/macOS lần đầu tích hợp SDK. Đã đọc [`README.md`](../README.md) và [`docs/MOBILE_API_INTEGRATION.md`](MOBILE_API_INTEGRATION.md).

---

## 1. Khởi tạo `ApeClient`

```swift
import AperoServiceKitSwift

@MainActor
final class AppEnvironment {
    let client: ApeClient
    let keychain: TokenKeychain   // app tự implement

    init() {
        let keychain = TokenKeychain()
        let store = TokenStore()
        // Inject token đã lưu (nếu có) ngay khi tạo client.
        if let pair = keychain.load() {
            Task { await store.update(access: pair.access, refresh: pair.refresh) }
        }

        let config = ApeConfig(
            appName: "MyApp",
            baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!,
            bundleId: Bundle.main.bundleIdentifier,
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            backgroundSessionIdentifier: "vn.apero.MyApp.apekit.bg",
            tokenStore: store,
            tokenRefresher: { [keychain] refreshToken in
                // App tự gọi /auth/refresh — KHÔNG gọi lại client.auth.refresh
                // (vòng tròn nếu vào lại withAuth401Retry).
                let req = URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/auth/refresh")!
                var urlReq = URLRequest(url: req)
                urlReq.httpMethod = "POST"
                urlReq.setValue("Bearer \(refreshToken)", forHTTPHeaderField: "Authorization")
                let (data, resp) = try await URLSession.shared.data(for: urlReq)
                guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    throw URLError(.userAuthenticationRequired)
                }
                struct Body: Decodable { struct Inner: Decodable { let accessToken, refreshToken: String }; let data: Inner }
                let body = try JSONDecoder().decode(Body.self, from: data)
                keychain.save(access: body.data.accessToken, refresh: body.data.refreshToken)
                return (accessToken: body.data.accessToken, refreshToken: body.data.refreshToken)
            },
            signatureProvider: nil   // bật khi backend yêu cầu signature
        )
        self.client = ApeClient(config: config)
        self.keychain = keychain
    }
}
```

**Lưu ý quan trọng:**
- `tokenRefresher` KHÔNG nên gọi `client.auth.refresh()` — sẽ vòng vào `withAuth401Retry` của SDK. Cách an toàn: hoặc tự gọi URLSession như ở trên, hoặc gọi `client.auth.refresh()` *chỉ thủ công* (không qua tokenRefresher closure).
- `TokenStore` là actor — mọi thao tác đều `await`.

---

## 2. Login + onboarding

```swift
func bootstrap(deviceId: String) async throws {
    let resp = try await client.auth.login(deviceId: deviceId)
    // Tokens đã tự được update vào TokenStore.
    keychain.save(access: resp.accessToken, refresh: resp.refreshToken)

    if resp.user.onboardingCompletedAt == nil {
        try await client.learning.onboarding(.init(
            currentCEFR: .A1,
            userName: "Minh",
            age: 25,
            targetCEFR: .B1,
            specificTarget: "Business meetings in English",
            topics: ["business", "travel"],
            deadlineWeeks: 12,
            studyDaysPerWeek: 5,
            lessonsPerWeek: 10,
            persona: "friendly",
            accent: "american",
            feedbackStyle: "encouraging",
            l1Language: "vi"
        ))
    }
}
```

---

## 3. Chọn + bắt đầu lesson

```swift
func startNextAvailableLesson() async throws -> String {
    let lessons = try await client.learning.listLessons()
    guard let next = lessons.first(where: { $0.status == .available }) else {
        throw NSError(domain: "App", code: 0,
                      userInfo: [NSLocalizedDescriptionKey: "No available lesson"])
    }
    let detail = try await client.learning.lessonDetail(id: next.id)
    // Hiển thị scenario, vocab, phrases cho user. Câu hỏi sẽ dùng sau khi conversation kết thúc.
    let convId = try await client.learning.createConversation(lessonId: detail.id)
    return convId
}
```

---

## 4. Stream session (SSE) — biến thể `AsyncThrowingStream`

```swift
@MainActor
final class SessionViewModel: ObservableObject {
    @Published var transcript: String = ""
    @Published var hint: String?
    @Published var progress: (Int, Int) = (0, 0)
    @Published var isQuizReady = false
    @Published var quizIds: [String] = []

    private var task: Task<Void, Never>?

    func openTurn(client: ApeClient, conversationId: String, message: String? = nil, audioKey: String? = nil) {
        task?.cancel()
        task = Task { [weak self] in
            guard let self else { return }
            let turn = SessionTurnRequest(message: message, audioUrl: audioKey)
            do {
                for try await event in client.learning.streamSession(conversationId: conversationId, turn: turn) {
                    await self.handle(event)
                }
            } catch let error as ApeError where error == .cancelled {
                // User back / view destroy — bình thường
            } catch {
                await self.showError(error)
            }
        }
    }

    private func handle(_ event: LearningStreamEvent) async {
        switch event {
        case .streamChunk(let content):
            transcript.append(content)
        case .lessonTurn(let payload):
            hint = payload.hint
            progress = (payload.progress.completed, payload.progress.total)
            if payload.flags.isFinished {
                quizIds = payload.selectedQuizIds
            }
        case .ttsReady(let key):
            // Prepend CDN base trước khi play
            play(audioKey: key)
        case .ttsError, .ttsTimeout:
            // Non-fatal — text vẫn hiển thị qua lesson_turn/stream_end
            break
        case .streamEnd(_, _, let finished, let ids):
            if finished { isQuizReady = true; quizIds = ids }
        case .error(let message):
            await showError(NSError(domain: "stream", code: 0,
                                    userInfo: [NSLocalizedDescriptionKey: message]))
        }
    }

    func stop() { task?.cancel() }
}
```

---

## 5. Quiz + scoring

```swift
func finishLesson(client: ApeClient, conversationId: String, quizIds: [String], answers: [String: UserAnswer]) async throws -> LessonScore {
    for quizId in quizIds {
        guard let answer = answers[quizId] else { continue }
        let result = try await client.learning.quizEval(
            conversationId: conversationId,
            request: .init(quizId: quizId, userAnswer: answer)
        )
        print("Quiz \(quizId): score=\(result.score), feedback=\(result.feedback ?? "-")")
    }
    let score = try await client.learning.scoreLesson(conversationId: conversationId)
    // Mỗi 3 completed lessons:
    if try await client.learning.progress().completedLessons % 3 == 0 {
        _ = try await client.learning.scoreOverall()
    }
    return score
}
```

`UserAnswer` polymorphic:
- MCQ → `.index(1)`
- READ_ALOUD / SENTENCE_BUILD → `.text("Hello world")`

---

## 6. Upload audio cho session turn

```swift
func sendVoiceTurn(client: ApeClient, conversationId: String, audioFile: URL, message: String) async throws {
    let key = try await client.upload.uploadFile(
        fileURL: audioFile,
        contentType: "audio/mpeg",
        onProgress: { fraction in
            print("upload \(Int(fraction * 100))%")
        }
    )
    let turn = SessionTurnRequest(message: message, audioUrl: key)
    for try await _ in client.learning.streamSession(conversationId: conversationId, turn: turn) {
        // ... handle events ...
    }
}
```

**Lưu ý**:
- Presigned URL `expiresIn` ~ 3600s. Nếu upload chậm hơn → S3 trả 403. Gọi lại flow này (sẽ xin URL mới).
- `onProgress` chạy trên background queue — UI update phải `@MainActor`.
- SDK không retry tự động cho presigned PUT (URL có thể đã hết hạn). Caller tự handle.

---

## 7. Xử lý error

```swift
do {
    _ = try await client.learning.listLessons()
} catch let error as ApeError {
    switch error {
    case .unauthorized(let code):
        // ERR15 hoặc ERR109 — token invalid hoàn toàn
        await client.config.tokenStore.clear()
        keychain.clear()
        navigateToLogin()
    case .api(let status, let errorCode, let message, let correlationId):
        // Match errorCode để hiện UI cụ thể
        switch ApeErrorCode(rawValue: errorCode) {
        case .ERR107: showLockedLessonError()
        case .ERR18: showRateLimitError(retryAfter: 60)
        case .ERR16: showValidationError(message)
        default:
            print("API \(status) [\(errorCode)] \(message ?? "") trace=\(correlationId ?? "?")")
            showGenericError()
        }
    case .transport:
        showOfflineBanner()
    case .cancelled:
        break  // user action
    default:
        showGenericError()
    }
}
```

`ApeError.api(...)` luôn có `errorCode` chuẩn từ backend — match qua `ApeErrorCode` enum hoặc raw string. Refresh-on-401 (ERR108) tự động — không cần catch riêng.

---

## 8. AppDelegate hook cho background upload

```swift
class AppDelegate: UIResponder, UIApplicationDelegate {
    var apeClient: ApeClient!   // hoặc DI từ environment

    func application(_ application: UIApplication,
                     handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        apeClient.handleBackgroundEvents(
            identifier: identifier,
            completionHandler: completionHandler
        )
    }
}
```

Bắt buộc khi dùng `backgroundSessionIdentifier`. Hiện tại Apero presigned-URL flow chạy foreground; background upload chỉ cần khi mở rộng cho endpoint khác.

---

## 9. Test pattern

Mock URLProtocol để test toàn bộ luồng (xem `Tests/AperoServiceKitSwiftTests/MockURLProtocol.swift`):

```swift
final class MyServiceTests: XCTestCase {
    override func tearDown() { MockURLProtocol.reset() }
    func testSomething() async throws {
        MockURLProtocol.responder = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(#"{"statusCode":200,"data":{}}"#.utf8))
        }
        let config = ApeConfig(
            appName: "T", baseURL: URL(string: "https://x.com")!,
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: config)
        // ... assert ...
    }
}
```

Test refresh-on-401, validate envelope, signature provider, retry — xem `HTTPClientTests.swift`. Test SSE parser từng event — xem `SSEParserTests.swift`. Test service-level — xem `ServiceTests.swift`.
