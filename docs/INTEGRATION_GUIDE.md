# AperoServiceKitSwift — Hướng dẫn tích hợp & Best Practices

Tài liệu này hướng dẫn iOS app **tích hợp** SDK `AperoServiceKitSwift` và đưa ra **best practices** cho flow login + lesson (list/detail/stream/quiz/score) + upload audio.

> Platform tối thiểu: iOS 16, macOS 13. Swift tools 5.10, Swift 6 strict concurrency aware.

---

## 1. Cài đặt

### 1.1 Local SPM (nhanh nhất khi dev SDK + app song song)

Xcode app → **File → Add Package Dependencies… → Add Local…** → chọn folder `AperoServiceKitSwift`. Vào target app → **Frameworks, Libraries, and Embedded Content** → thêm `AperoServiceKitSwift`.

### 1.2 Remote SPM (đã push lên git)

Trong `Package.swift` của app:

```swift
.package(url: "<repo-url>", branch: "develop"),
// hoặc cố định tag
.package(url: "<repo-url>", from: "1.0.0"),
```

### 1.3 XCFramework (closed-source binary distribution)

```bash
./Scripts/build-xcframework.sh
```

→ tạo `build/AperoServiceKitSwift.xcframework`. Kéo thả vào target app, chọn **Embed & Sign**. Cần Homebrew `xcbeautify` để output đẹp; script đã `BUILD_LIBRARY_FOR_DISTRIBUTION=YES` nên ABI ổn định.

---

## 2. Khởi tạo SDK

Toàn bộ public surface gói trong `ApeClient` (compose `auth` + `learning` + `upload`).

### 2.1 Config tối thiểu

```swift
import AperoServiceKitSwift

let config = ApeConfig(
    baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!
)
let client = ApeClient(config: config)
```

Tất cả các header định danh app (`App-name`, `x-api-bundleid`, `x-api-key`) đều optional. Nếu server không yêu cầu thì có thể bỏ.

### 2.2 Config production-ready

```swift
let config = ApeConfig(
    appName: "MyApp",                            // -> header App-name (optional)
    baseURL: URL(string: "https://api.apero.vn/")!,
    bundleId: Bundle.main.bundleIdentifier,       // -> header x-api-bundleid (optional)
    apiKey: AppSecrets.apeApiKey,                 // -> header x-api-key (optional)
    headerMode: .merge,                           // .merge (default) hoặc .customOnly
    timestampConfig: TimestampConfig(path: "api/timestamp"),  // tự fetch + cache + inject
    backgroundSessionIdentifier: "vn.apero.MyApp.apekit.bg",  // bắt buộc nếu dùng backgroundUpload
    tokenStore: TokenStore(),                     // app sẽ inject token persist sau init
    tokenRefresher: { refreshToken in
        // Closure được gọi khi nhận ERR108. Đề nghị gọi thẳng AuthService.refresh()
        // (xem Best Practice §6.2).
        let resp = try await client.auth.refresh()
        return (accessToken: resp.accessToken, refreshToken: resp.refreshToken)
    }
)
let client = ApeClient(config: config)
```

> **Lưu ý vòng tham chiếu**: closure `tokenRefresher` capture `client` → giữ nguyên hoặc dùng `unowned` tùy chiến lược lifetime của bạn.

### 2.3 Khi nào dùng `.customOnly`?

Khi app đã có sẵn middleware chèn header signature riêng (ví dụ chữ ký HMAC tự build hoàn toàn). Lúc này SDK **không** thêm `Content-Type`, `Accept`, `App-name`, `Authorization` — bạn phải tự lo qua `customHeaders` / `extraHeaders`.

---

## 3. Vòng đời SDK trong app

```
AppDelegate / @main App
        │
        ├─ Load token persist (Keychain) ──▶ TokenStore.update(...)
        │
        ├─ Tạo ApeConfig + ApeClient (singleton)
        │
        ├─ application(_:handleEventsForBackgroundURLSession:...) ──▶ client.handleBackgroundEvents(...)
        │
        └─ Scene lifecycle: foreground → client.refreshTimestamp() (nếu xài timestamp sync)
```

### 3.1 Singleton vs DI

`ApeClient` được thiết kế **giữ 1 instance** xuyên app vì:

- Cùng share `URLSession`, `URLSessionConfiguration.background(...)`, `TimestampManager`, `BackgroundUploader`.
- `backgroundSessionIdentifier` Apple yêu cầu **unique per app process** → không tạo nhiều instance được.

Đề xuất pattern (SwiftUI):

```swift
@MainActor
final class ApeContainer: ObservableObject {
    static let shared = ApeContainer()
    let client: ApeClient

    private init() {
        let config = ApeConfig(/* ... */)
        self.client = ApeClient(config: config)
    }
}
```

Nếu app dùng DI (Resolver / Factory / Needle), bind `ApeClient` ở **singleton scope**.

### 3.2 AppDelegate hook (bắt buộc nếu dùng background upload)

```swift
func application(
    _ application: UIApplication,
    handleEventsForBackgroundURLSession identifier: String,
    completionHandler: @escaping () -> Void
) {
    ApeContainer.shared.client.handleBackgroundEvents(
        identifier: identifier,
        completionHandler: completionHandler
    )
}
```

Không wire hook này thì iOS sẽ không gọi callback hoàn tất background upload.

### 3.3 Foreground/background timestamp

Nếu config có `timestampConfig`, SDK tự fetch 1 lần khi init và cache. Sau khi app trở về foreground (đã sleep lâu), nên `await client.refreshTimestamp()` để tránh chữ ký lệch:

```swift
.onChange(of: scenePhase) { _, newPhase in
    if newPhase == .active {
        Task { await ApeContainer.shared.client.refreshTimestamp() }
    }
}
```

---

## 4. Auth flow

```
┌──────────┐  login(deviceId)   ┌──────────────┐
│   App    │ ──────────────────▶│ AuthService  │
└──────────┘                    └──────┬───────┘
                                       │
                                       │ tự update tokenStore
                                       ▼
                              ┌────────────────┐
                              │  TokenStore    │
                              │  (in-memory)   │
                              └────────────────┘
       App persist Keychain ◀───────┘
```

### 4.1 Login

```swift
let resp = try await client.auth.login(deviceId: deviceId())
// resp.accessToken / resp.refreshToken / resp.user
```

SDK đã tự `tokenStore.update(...)` — app chỉ cần persist sang Keychain:

```swift
try await KeychainStore.save(resp.accessToken, resp.refreshToken)
```

### 4.2 Refresh (đa số được SDK gọi tự động)

```swift
let resp = try await client.auth.refresh()
try await KeychainStore.save(resp.accessToken, resp.refreshToken)
```

`refresh()` đọc `refreshToken` từ `tokenStore` và đặt nó vào `Authorization` (override Bearer access).

### 4.3 Me

```swift
let user = try await client.auth.me()  // GET /auth/me, đính kèm Bearer access tự động
```

### 4.4 Logout

```swift
try await client.auth.logout()
await client.config.tokenStore.clear()  // CHÚ Ý: app phải tự gọi
try await KeychainStore.clear()
```

> SDK **không** tự clear tokenStore sau logout — caller chủ động gọi.

---

## 5. Lesson flow (đầu → cuối)

```
listLessons() ──▶ chọn lesson
                          │
                          ▼
                lessonDetail(id)
                          │
                          ▼
                createConversation(lessonId)  ──▶  conversationId
                          │
                          ▼
       ┌──────────  streamSession(conversationId)  ────────────┐
       │                                                       │
       │   SSE events: streamChunk → lessonTurn → ttsReady     │
       │                            → streamEnd (isFinished?)  │
       │                                                       │
       └─────── isFinished == true ──▶ mở quiz screen ─────────┘
                          │
                          ▼
                quizEval(conversationId, request) × N
                          │
                          ▼
                scoreLesson(conversationId)   ──▶ LessonScore
                          │
                          ▼
       (mỗi 3 lesson)   scoreOverall()        ──▶ OverallProfile
```

### 5.1 List + filter status

```swift
let lessons = try await client.learning.listLessons()
let available = lessons.filter { $0.status == .available }
let locked = lessons.filter { $0.status == .locked }
let done = lessons.filter { $0.status == .completed }
```

### 5.2 Lesson detail + 3 loại question

```swift
let detail = try await client.learning.lessonDetail(id: lessonId)
for q in detail.questions {
    switch q.payload {
    case .mcq(let options, let correctIndex): ...
    case .readAloud(let promptDisplay):       ...
    case .sentenceBuild(let wordGiven, let examples): ...
    case .unknown:                             continue
    }
}
```

### 5.3 Tạo conversation & stream session (SSE)

```swift
let conversationId = try await client.learning.createConversation(lessonId: lessonId)

let stream = client.learning.streamSession(conversationId: conversationId)
do {
    for try await event in stream {
        switch event {
        case .streamChunk(let content):
            await appendToChatBubble(content)
        case .lessonTurn(let payload):
            await renderHint(payload.hint)
            await renderProgress(payload.progress)
        case .ttsReady(let key):
            await playAudio(cdnBase + key)   // key là RELATIVE, nhớ prepend CDN
        case .ttsError, .ttsTimeout:
            break                            // non-fatal, fall back text only
        case .streamEnd(_, _, let isFinished, let quizIds):
            if isFinished { await openQuizScreen(quizIds: quizIds) }
        case .error(let message):
            throw NSError(...) // fatal
        }
    }
} catch is CancellationError {
    // user rời màn — không phải lỗi
} catch let err as ApeError where err == .cancelled {
    // cùng case như trên (SDK đã quy về .cancelled)
} catch {
    showError(error)
}
```

#### Turn user reply (text only)

```swift
let turn = SessionTurnRequest(message: "I want to order a coffee.")
let stream = client.learning.streamSession(conversationId: conversationId, turn: turn)
```

#### Turn user reply có audio (recommended cho speaking lesson)

```swift
// 1. Upload audio lên S3 qua presigned URL
let key = try await client.upload.uploadAudio(
    data: audioData,
    fileName: "rec_\(UUID().uuidString).m4a",
    contentType: "audio/m4a"
)

// 2. Gửi turn kèm key
let turn = SessionTurnRequest(message: transcript, audioUrl: key)
let stream = client.learning.streamSession(conversationId: conversationId, turn: turn)
```

#### Cancel stream

```swift
let streamTask = Task {
    for try await event in client.learning.streamSession(conversationId: cid) {
        handle(event)
    }
}

// Cancel khi user rời màn / nhấn Stop
streamTask.cancel()
```

Hoặc dùng closure API → giữ `StreamTask`:

```swift
let task = client.learning.streamSession(
    conversationId: cid,
    onEvent: { event in /* ... */ },
    onComplete: { result in /* ... */ }
)
task.cancel()
```

Hoặc Combine:

```swift
client.learning.streamSessionPublisher(conversationId: cid)
    .receive(on: DispatchQueue.main)
    .sink(receiveCompletion: { ... }, receiveValue: { event in ... })
    .store(in: &cancellables)
```

### 5.4 Quiz eval

```swift
// MCQ: index
_ = try await client.learning.quizEval(
    conversationId: cid,
    request: QuizEvalRequest(quizId: q.id, userAnswer: .index(2))
)

// READ_ALOUD / SENTENCE_BUILD: text
_ = try await client.learning.quizEval(
    conversationId: cid,
    request: QuizEvalRequest(quizId: q.id, userAnswer: .text("Where is the train station?"))
)
```

### 5.5 Finalize lesson + overall profile

```swift
let lessonScore = try await client.learning.scoreLesson(conversationId: cid)
// lessonScore.scores.lScore, .dims.d1...d6, .vocabScores, .summary, .topTip

// Mỗi 3 lessons completed: refresh overall profile
if shouldRefreshOverall() {
    let profile = try await client.learning.scoreOverall()
    // profile.estimatedCEFR, .strengths, .weaknesses
}
```

### 5.6 Timeout (nếu user idle quá lâu)

```swift
let resp = try await client.learning.sessionTimeout(conversationId: cid, type: .lesson)
// resp.selectedQuizIds — server vẫn cho phép user làm quiz
```

### 5.7 Progress + rolling score

```swift
let p = try await client.learning.progress()
// p.totalLessons, .completedLessons, .progressPercent, .currentLevel

let rs = try await client.learning.rollingScore(
    startDate: Calendar.current.date(byAdding: .day, value: -7, to: .now)!,
    endDate: .now
)
// rs.overallScore == nil khi sessionCount < 3
```

---

## 6. Best Practices

### 6.1 Persist token đúng cách

`TokenStore` mặc định in-memory. **App phải tự** persist + restore:

```swift
final class KeychainStore {
    static func save(access: String, refresh: String) async throws { /* SecItem... */ }
    static func load() async throws -> (access: String, refresh: String)? { /* ... */ }
    static func clear() async throws { /* ... */ }
}

// Lúc app khởi động:
let stored = try? await KeychainStore.load()
let tokenStore = TokenStore(
    accessToken: stored?.access,
    refreshToken: stored?.refresh
)
let config = ApeConfig(/* ... */, tokenStore: tokenStore)
let client = ApeClient(config: config)
```

**Không dùng UserDefaults** cho refresh token — không mã hóa.

### 6.2 `tokenRefresher` → gọi thẳng `auth.refresh()`

```swift
tokenRefresher: { _ in
    let resp = try await client.auth.refresh()  // SDK tự cập nhật tokenStore
    return (resp.accessToken, resp.refreshToken)
}
```

`AuthService.refresh()` chạy qua `sendUnwrappedNoAuthRetry` → **không** đệ quy gọi lại `tokenRefresher`. An toàn.

Sau khi closure return, SDK retry request gốc 1 lần với access mới.

### 6.3 Phân loại error rõ ràng (App layer)

```swift
do {
    try await client.learning.scoreLesson(conversationId: cid)
} catch let ApeError.api(_, code, _, _) where code == ApeErrorCode.ERR108.rawValue {
    // Không bao giờ vào đây nếu đã set tokenRefresher — SDK xử lý sẵn
} catch ApeError.unauthorized {
    // refresh đã fail / không có refresh token → force logout
    await ApeContainer.shared.signOut()
} catch let ApeError.api(_, code, _, _) where code == ApeErrorCode.ERR107.rawValue {
    showAlert("Lesson chưa được mở khoá")
} catch let ApeError.api(_, code, msg, _) where code == ApeErrorCode.ERR16.rawValue {
    showAlert("Dữ liệu không hợp lệ: \(msg ?? "")")
} catch let ApeError.api(_, code, _, _) where code == ApeErrorCode.ERR18.rawValue {
    showAlert("Bạn đang gọi quá nhanh, thử lại sau ít phút")
} catch ApeError.cancelled {
    // user rời màn — bỏ qua
} catch ApeError.transport, ApeError.server {
    showRetryBanner()
} catch {
    showAlert(error.localizedDescription)
}
```

> SDK throw raw `String` errorCode trong `ApeError.api(..., errorCode:, ...)`. Match qua `ApeErrorCode.ERRxxx.rawValue` để đỡ typo.

### 6.4 Bọc SDK trong **App-Service Layer** (KHÔNG xài `ApeClient` trực tiếp ở View)

```swift
@MainActor
final class LessonService: ObservableObject {
    private let client: ApeClient
    init(client: ApeClient = ApeContainer.shared.client) { self.client = client }

    func loadLessonScreen(lessonId: String) async throws -> LessonDetail {
        // có thể thêm caching, transform DTO → ViewModel ở đây
        try await client.learning.lessonDetail(id: lessonId)
    }
}
```

Lợi ích:

- View không phụ thuộc SDK → dễ test (inject mock).
- Cache layer / analytics nằm gọn 1 chỗ.
- Đổi SDK / version không phải sửa View.

### 6.5 Stream cancellation đúng cách trong SwiftUI

```swift
struct LessonStreamView: View {
    @State private var streamTask: Task<Void, Never>?

    var body: some View {
        ChatView()
            .onAppear { streamTask = Task { await runStream() } }
            .onDisappear { streamTask?.cancel() }
    }

    func runStream() async {
        do {
            for try await event in client.learning.streamSession(conversationId: cid) {
                if Task.isCancelled { return }
                handle(event)
            }
        } catch { /* ... */ }
    }
}
```

Cancel task SwiftUI = SDK đóng SSE = server dừng generate → tiết kiệm token.

### 6.6 Audio upload: foreground vs background

- **Foreground** (mặc định, qua `uploadAudio`): file nhỏ < 5MB, user đang đợi. Đơn giản, có progress.
- **Background**: file lớn hoặc cho phép user thoát app. Cần `backgroundSessionIdentifier` + AppDelegate hook. Multipart body được ghi tạm vào `tmp/` — đảm bảo có space.

> Trong learning flow hiện tại, audio là 1 turn của hội thoại → user đang đợi → **dùng foreground** là phù hợp.

### 6.7 Re-use conversation thay vì tạo mới mỗi turn

```swift
// ❌ SAI: tạo conversation mới cho mỗi user message
let cid = try await client.learning.createConversation(lessonId: id)
let stream = client.learning.streamSession(conversationId: cid, turn: turn1)
// ... rồi lại createConversation cho turn2 → mất context

// ✅ ĐÚNG: 1 lesson = 1 conversation, nhiều turn
let cid = try await client.learning.createConversation(lessonId: id)
for turn in turns {
    for try await event in client.learning.streamSession(conversationId: cid, turn: turn) {
        handle(event)
    }
}
```

Lưu `conversationId` vào ViewModel của lesson session.

### 6.8 TTS audio URL — prepend CDN base

Event `ttsReady(audioUrl:)` và `LessonTurnPayload`-related đều trả **relative S3 key**:

```swift
case .ttsReady(let key):
    let fullURL = URL(string: AppConfig.cdnBase + key)!
    audioPlayer.play(fullURL)
```

CDN base nên cấu hình theo môi trường (dev/prod) — **không hardcode** trong SDK.

### 6.9 Concurrency: dispatch UI lên main

```swift
for try await event in stream {
    await MainActor.run { handleUIUpdate(event) }
}
```

Hoặc đánh dấu method là `@MainActor`:

```swift
@MainActor
func handle(_ event: LearningStreamEvent) { /* ... */ }
```

### 6.10 Test với mock URLProtocol

Inject `URLSessionConfiguration` qua `sessionConfiguration` của `ApeConfig` để mock network:

```swift
let cfg = URLSessionConfiguration.ephemeral
cfg.protocolClasses = [MockURLProtocol.self]
let config = ApeConfig(baseURL: ..., sessionConfiguration: cfg)
```

Xem `Tests/AperoServiceKitSwiftTests/MockURLProtocol.swift` để tham khảo.

> **Lưu ý**: background upload **không** mock được qua `URLProtocol` — phải test trên device thật.

---

## 7. Mã ví dụ end-to-end — Login & Lesson screen

### 7.1 `ApeContainer`

```swift
import AperoServiceKitSwift
import Foundation

@MainActor
final class ApeContainer {
    static let shared = ApeContainer()

    let client: ApeClient

    private init() {
        let restored = (try? KeychainStore.loadSync()) ?? (nil, nil)
        let tokenStore = TokenStore(accessToken: restored.0, refreshToken: restored.1)

        // tạm thời capture nil, sẽ override sau init
        var clientHolder: ApeClient!

        let config = ApeConfig(
            appName: "MyApp",
            baseURL: URL(string: "https://api.apero.vn/")!,
            bundleId: Bundle.main.bundleIdentifier,
            apiKey: AppSecrets.apeApiKey,
            backgroundSessionIdentifier: "\(Bundle.main.bundleIdentifier!).apekit.bg",
            tokenStore: tokenStore,
            tokenRefresher: { _ in
                let resp = try await clientHolder.auth.refresh()
                try? KeychainStore.save(access: resp.accessToken, refresh: resp.refreshToken)
                return (resp.accessToken, resp.refreshToken)
            }
        )
        self.client = ApeClient(config: config)
        clientHolder = self.client
    }

    func signOut() async {
        try? await client.auth.logout()
        await client.config.tokenStore.clear()
        try? KeychainStore.clear()
    }
}
```

### 7.2 `AuthViewModel`

```swift
@MainActor
final class AuthViewModel: ObservableObject {
    @Published var state: State = .idle
    enum State { case idle, loading, signedIn(User), error(String) }

    func signIn(deviceId: String) async {
        state = .loading
        do {
            let resp = try await ApeContainer.shared.client.auth.login(deviceId: deviceId)
            try? KeychainStore.save(access: resp.accessToken, refresh: resp.refreshToken)
            state = .signedIn(resp.user)
        } catch ApeError.api(_, let code, let msg, _) {
            state = .error("[\(code)] \(msg ?? "Login failed")")
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}
```

### 7.3 `LessonStreamViewModel`

```swift
@MainActor
final class LessonStreamViewModel: ObservableObject {
    @Published var transcript: String = ""
    @Published var hint: String?
    @Published var audioURL: URL?
    @Published var isFinished: Bool = false
    @Published var quizIds: [String] = []
    @Published var error: String?

    private var streamTask: Task<Void, Never>?
    private var conversationId: String?

    func start(lessonId: String) async {
        do {
            self.conversationId = try await ApeContainer.shared.client.learning
                .createConversation(lessonId: lessonId)
            await sendTurn(SessionTurnRequest())  // opening turn
        } catch {
            self.error = error.localizedDescription
        }
    }

    func sendTurn(_ turn: SessionTurnRequest) async {
        guard let cid = conversationId else { return }
        streamTask?.cancel()
        streamTask = Task { [weak self] in
            guard let self else { return }
            do {
                for try await event in ApeContainer.shared.client.learning.streamSession(
                    conversationId: cid, turn: turn
                ) {
                    if Task.isCancelled { return }
                    self.handle(event)
                }
            } catch ApeError.cancelled {
                // user rời màn
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func handle(_ event: LearningStreamEvent) {
        switch event {
        case .streamChunk(let c):
            transcript += c
        case .lessonTurn(let payload):
            hint = payload.hint
        case .ttsReady(let key):
            audioURL = URL(string: AppConfig.cdnBase + key)
        case .ttsError, .ttsTimeout:
            break
        case .streamEnd(_, _, let finished, let ids):
            isFinished = finished
            quizIds = ids
        case .error(let m):
            error = m
        }
    }

    func cancel() { streamTask?.cancel() }
}
```

### 7.4 SwiftUI view

```swift
struct LessonStreamScreen: View {
    @StateObject var vm = LessonStreamViewModel()
    let lessonId: String

    var body: some View {
        VStack {
            ScrollView { Text(vm.transcript) }
            if let hint = vm.hint { Text("💡 \(hint)").font(.caption) }
            // ... input bar ...
        }
        .task { await vm.start(lessonId: lessonId) }
        .onDisappear { vm.cancel() }
        .alert("Error", isPresented: .constant(vm.error != nil)) {
            Button("OK") { vm.error = nil }
        } message: { Text(vm.error ?? "") }
    }
}
```

---

## 8. Checklist trước khi release

- [ ] `baseURL` đã trỏ về **production** (không phải dev).
- [ ] `apiKey`, secrets không hardcode — đọc từ build config / Keychain.
- [ ] Token persist sang Keychain (không UserDefaults).
- [ ] `tokenRefresher` được set; flow logout xử lý `ApeError.unauthorized`.
- [ ] AppDelegate hook `handleEventsForBackgroundURLSession` (nếu dùng background upload).
- [ ] `backgroundSessionIdentifier` **unique** theo bundle ID.
- [ ] `refreshTimestamp()` gọi khi scene về `.active` (nếu xài timestamp sync).
- [ ] Stream task cancel `onDisappear` để không leak / không tốn token AI.
- [ ] CDN base configurable theo môi trường, prepend khi nhận `ttsReady`.
- [ ] Error handling phân biệt: `.cancelled` (silent), `.unauthorized` (logout), `.api(ERR107)` (alert), `.transport/.server` (retry banner).
- [ ] Unit test inject `sessionConfiguration` mock; integration test cho background upload chạy trên device.

---

## 9. Tham khảo

- `CLAUDE.md` (root) — Architecture overview của SDK.
- `docs/MOBILE_API_INTEGRATION.md` — Spec API server-side.
- `docs/MODULE_FLOW.md` — Sơ đồ flow giữa các module.
- `docs/APERO_USAGE.md` — Cheatsheet ngắn về cách dùng từng API.
