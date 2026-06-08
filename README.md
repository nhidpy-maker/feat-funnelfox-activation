# AperoServiceKitSwift

Thư viện iOS/macOS wrap **Apero Learning API**. Đóng gói SPM (source) hoặc XCFramework (binary closed-source).

**Repository:** [github.com/Apero-Vibecode/VSL-AperoServiceKitSwift](https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift)

Tên module SPM: `AperoServiceKitSwift` — `import AperoServiceKitSwift`

- **Platform:** iOS 16+, macOS 13+
- **Swift:** 5.10+, hỗ trợ Swift 6 strict concurrency
- **API style:** async/await · Combine Publisher · closure callback
- **Streaming:** SSE (Server-Sent Events) cho session learning với 7 event types
- **Upload:** foreground + background URLSession + presigned-URL flow (raw PUT)
- **Auth:** access + refresh token, tự refresh khi `ERR108`

---

## Mục lục
1. [Kiến trúc](#1-kiến-trúc)
2. [Cài đặt](#2-cài-đặt)
3. [Khởi tạo](#3-khởi-tạo)
4. [Auth (login / refresh / me / logout)](#4-auth)
5. [Learning flow — non-stream](#5-learning-non-stream)
6. [Learning flow — stream session (SSE)](#6-learning-stream-session)
7. [Explore flow](#7-explore-flow)
8. [Upload qua presigned URL](#8-upload-qua-presigned-url)
9. [Subscriptions (Apple + Stripe)](#9-subscriptions)
10. [Error model + retry](#10-error-model--retry)
11. [Test với `URLProtocol` mock](#11-test)
12. [Mở rộng](#12-mở-rộng)

> **Có gì mới ở phiên bản này (2026-06)?** Xem [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md) — hướng dẫn migrate các phần đã đổi: `flags.missionMomentTitle` trong SSE, khối `apple`/`stripe` của `/subscriptions/current` về cùng shape (**breaking**), `appleRegister` deprecated.

---

## 1. Kiến trúc

```
Sources/AperoServiceKitSwift/
├── Core/         Public API: ApeClient, ApeConfig, ApeError, TokenStore, AuthService,
│                              LearningService, ExploreService, SubscriptionService, UploadService
├── Models/       Public DTOs: Auth/, Learning/, Explore/, Subscription/, Upload/
├── Networking/   Internal: HTTPClient, Endpoint, ApeEnvelope,
│                            *Uploader, MultipartFormData, RetryPolicy, TimestampManager
└── Streaming/    Internal: LearningSSEParser; Public: LearningStreamEvent
```

Single source of truth:

```
ApeClient
  ├── auth          ──┐
  ├── learning      ──┤
  ├── explore       ──┼─► HTTPClient ─► Endpoint.makeRequest ─► ApeConfig.buildHeaders
  ├── subscriptions ──┤            │                        │
  └── upload        ──┘            ▼                        ▼
                             URLSession        TokenStore (snapshot accessToken)
                                               + TimestampManager
                                               + signatureProvider closure
```

Toàn bộ request đi qua `HTTPClient` → `Endpoint.makeRequest` → `ApeConfig.buildHeaders`.
Không có path nào tự build `URLRequest` ngoài `HTTPClient.putAbsolute` (dành riêng presigned PUT).

---

## 2. Cài đặt

### Option 1: SPM qua GitHub

Thêm vào `Package.swift`:

```swift
.package(url: "https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift.git", from: "1.0.0")
```

Hoặc trong Xcode: **File → Add Package Dependencies** → nhập URL:
```
https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift.git
```

### Option 2: XCFramework (binary)

Chạy script build:
```bash
./Scripts/build-xcframework.sh
```
→ Output: `build/AperoServiceKitSwift.xcframework`

Kéo `AperoServiceKitSwift.xcframework` vào Xcode project và đảm bảo **Embed & Sign** được chọn.

---

## 3. Khởi tạo

```swift
import AperoServiceKitSwift

let config = ApeConfig(
    appName: "MyApp",
    baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!,
    bundleId: "vn.apero.MyApp",
    // Optional: timestamp sync với server
    timestampConfig: TimestampConfig(path: "api/timestamp"),
    // Optional: closure refresh — gọi khi backend trả ERR108
    tokenRefresher: { refreshToken in
        // App tự gọi POST /auth/refresh (hoặc AuthService) và trả token mới.
        let url = URL(string: "...")!
        // ... fetch ...
        return (accessToken: "newAccess", refreshToken: "newRefresh")
    },
    // Optional: signature x-api-signature (scheme do app cung cấp)
    signatureProvider: { method, path, body, timestamp in
        // App implement HMAC-SHA256 hoặc scheme khác.
        return "your-signature"
    }
)
let client = ApeClient(config: config)
```

**Persist token:** SDK chỉ giữ token in-memory trong `TokenStore` actor. App tự lưu Keychain/UserDefaults và inject lại khi khởi động:

```swift
let (access, refresh) = await keychain.loadTokens()
await config.tokenStore.update(access: access, refresh: refresh)
```

---

## 4. Auth

```swift
// Login (no auth required) — tự update tokenStore
let login = try await client.auth.login(deviceId: deviceId)
await keychain.save(access: login.accessToken, refresh: login.refreshToken)

// Refresh (manual). Tự update tokenStore.
// Hàm này dùng refreshToken trong Authorization header.
let refreshed = try await client.auth.refresh()

// Current user
let me = try await client.auth.me()

// Logout
try await client.auth.logout()
await config.tokenStore.clear()
```

`ApeError.unauthorized(errorCode:)` → caller phải clear token và redirect login.

---

## 5. Learning — non-stream

```swift
// Onboarding (sau lần login đầu)
try await client.learning.onboarding(.init(
    currentCEFR: .A1,
    userName: "Minh",
    targetCEFR: .B1,
    lessonsPerWeek: 10
))

// List + chọn lesson
let lessons = try await client.learning.listLessons()
let detail  = try await client.learning.lessonDetail(id: lessons[0].id)

// Tạo conversation gắn với lesson
let convId = try await client.learning.createConversation(lessonId: detail.id)

// Sau khi học xong (xem §6), chấm quiz từng câu
for quizId in selectedQuizIds {
    let result = try await client.learning.quizEval(
        conversationId: convId,
        request: .init(quizId: quizId, userAnswer: .index(1))
    )
}

// Finalize lesson score
let score = try await client.learning.scoreLesson(conversationId: convId)

// Mỗi 3 lessons → refresh overall profile
let profile = try await client.learning.scoreOverall()

// Timeout (khi client-side timer hết)
let timeout = try await client.learning.sessionTimeout(conversationId: convId, type: .lesson)

// Progress
let progress = try await client.learning.progress()
let rolling = try await client.learning.rollingScore(
    startDate: Date.now.addingTimeInterval(-30*86400),
    endDate: Date.now
)
let history = try await client.learning.lessonScoreHistory(lessonId: detail.id)
```

---

## 6. Learning — stream session (SSE)

```swift
// Async/await — 3 biến thể đều build trên cùng AsyncThrowingStream gốc

// Mở turn đầu (greeting) — body rỗng
for try await event in client.learning.streamSession(conversationId: convId) {
    switch event {
    case .streamChunk(let content):
        textBuffer.append(content)
    case .lessonTurn(let payload):
        showCorrection(payload.correction)
        renderNPC(payload.npcLines)            // [NpcLine]: emotion/action/pace/emphasis
        // Mission moment: hiển thị tiêu đề mission đang tới + đánh dấu mission vừa xong
        if payload.flags.missionMoment {
            showMissionMoment(title: payload.flags.missionMomentTitle)
        }
        markCompleted(payload.flags.justCompleted)   // [String] mission IDs vừa hoàn thành turn này
        if payload.flags.isFinished {
            prepareQuiz(payload.selectedQuizIds)
        }
    case .ttsReady(let key):
        play(url: cdnBase.appendingPathComponent(key))
    case .ttsError, .ttsTimeout:
        // non-fatal — show text only
        break
    case .streamEnd(_, _, let isFinished, let quizIds):
        if isFinished { showQuizScreen(quizIds) }
    case .error(let message):
        showError(message)
    }
}

// Closure variant — cho UIKit
let streamTask = client.learning.streamSession(
    conversationId: convId,
    turn: SessionTurnRequest(message: "I worked at ABC Corp"),
    onEvent: { event in ... },
    onComplete: { result in ... }
)
// streamTask.cancel() khi user back/destroy

// Combine variant
#if canImport(Combine)
let cancellable = client.learning
    .streamSessionPublisher(conversationId: convId)
    .receive(on: DispatchQueue.main)
    .sink(receiveCompletion: { ... }, receiveValue: { event in ... })
#endif
```

7 event types: `streamChunk`, `lessonTurn`, `ttsReady`, `ttsError`, `ttsTimeout`, `streamEnd`, `error`. Event type không nhận biết bị **skip** (forward-compat khi server thêm event mới).

> **`lesson_turn` fields** (`LessonTurnPayload`): `npcLines: [NpcLine]` (diễn xuất NPC), `displayMissions: [String]`, `flags.justCompleted: [String]` (mission IDs vừa xong), `flags.missionMomentTitle: String?` (tiêu đề mission moment — `nil` khi `missionMoment == false`).

### Talk timer (pause/resume)

Timer talk **bắt đầu thật sự khi user gửi message đầu tiên** qua `streamSession`. Dùng `talkEnd`/`talkStart` để pause/resume khi user rời/quay lại màn talk:

```swift
// User rời màn talk (background, chuyển màn) → PHẢI gọi để chốt giờ, tránh tính nhầm thời gian treo app
let paused = try await client.learning.talkEnd(conversationId: convId)   // running → pending

// Quay lại màn talk → resume + đồng bộ remainingSec cho đồng hồ
let resumed = try await client.learning.talkStart(conversationId: convId) // pending → running
// state: notStarted | running | pending | expired  (+ timeTalkSec / elapsedSec / remainingSec)
```

> ⚠️ **Bot độc thoại KHÔNG đốt giờ.** Chừng nào user chưa nhắn câu đầu, đồng hồ đứng yên dù bot nói nhiều lượt — chuỗi "vào lesson → bot nói → user im lặng → `talkEnd` → `talkStart`" sẽ trả `notStarted`, `remainingSec == timeTalkSec` (không phải bug). FE tự xử lý timeout-im-lặng phía client trong giai đoạn này.

---

## 7. Explore flow

Flow song song với Learning Path: user duyệt **Context → Topic → Scenario**, chọn 1 lesson (1 lesson / CEFR level), rồi vào pipeline session/quiz/score **y hệt LP**.

```swift
// 1. List context (Work, Daily Life, Travel, ...)
let contexts = try await client.explore.listContexts()

// 2. Topics + scenarios trong 1 context. `level` optional — bỏ qua = tất cả level.
let topics = try await client.explore.listTopics(
    contextId: contexts[0].id,
    level: .B1
)

// 3. Mỗi scenario có sẵn `availableLessons` (A1→C2, 1 lesson/level).
//    Pick lesson user chọn (UI nên highlight `recommended == true`).
let scenario = topics[0].scenarios[0]
let lesson = scenario.availableLessons.first { $0.recommended } ?? scenario.availableLessons[0]

// 4. Tạo conversation với `source: .explore` — bắt buộc cho Explore.
let conv = try await client.learning.createConversation(
    lessonId: lesson.lessonId,
    source: .explore
)

// 5. Stream session → quiz → score — IDENTICAL với LP flow ở §6.
for try await event in client.learning.streamSession(conversationId: conv.id) { ... }
let score = try await client.learning.scoreLesson(conversationId: conv.id)

// 6. Reset progress 1 scenario (mất hết completion, conversation cũ bị soft-delete).
_ = try await client.explore.resetScenario(scenarioId: scenario.id)
```

**`ExploreScenarioState` cho UI button**:
- `.start` — chưa học bài nào trong scenario.
- `.resume` — đang dở (`0 < completedCount < totalCount`).
- `.startOver` — đã hoàn thành tất cả level (gợi ý gọi `resetScenario`).

> Side-effect của `scoreLesson` ở Explore: `ExploreCompletion` được upsert (progress % auto-update), conversation bị soft-delete, **không** lưu `LessonScore` vào DB. `nextLesson` có thể `nil` khi user đang ở `C2`.

---

## 8. Upload qua presigned URL

```swift
// Upload audio mp3
let key = try await client.upload.uploadAudio(
    data: audioData,
    fileName: "recording.mp3",
    contentType: "audio/mpeg",
    onProgress: { fraction in print("upload \(fraction*100)%") }
)
// Dùng key làm audioUrl cho session turn:
let turn = SessionTurnRequest(message: "Hello", audioUrl: key)
```

Flow internal:
1. `GET /upload/presigned-url?fileName=...&contentType=...&size=...` → `{url, key}`.
2. `PUT <url>` raw binary (SDK **không** inject Authorization/App-name — presigned URL đã ký).
3. Trả `key`.

> **Lưu ý**: presigned URL hết hạn sau `expiresIn` giây (thường ~1h). Upload chậm hơn → S3 trả 403, caller tự xin URL mới.

---

## 9. Subscriptions

`client.subscriptions` đọc trạng thái gói và định danh email mua qua funnel (FunnelFox/Stripe).

```swift
// Trạng thái gói hiện tại — bật/tắt UI Pro
let sub = try await client.subscriptions.current()
if sub.isActive {
    showPro()
}

// Định danh email đã mua gói trên funnel (gắn gói vào tài khoản + set email cho máy)
let reg = try await client.subscriptions.stripeRegister(email: "user@example.com")
```

**`CurrentSubscription`** có 2 khối, **giờ cùng shape** (`ProviderSubscriptionBlock` — passthrough Midas):

| Khối | Gắn theo | Khi nào có dữ liệu |
|---|---|---|
| `apple` | **thiết bị** | mua IAP qua StoreKit có gắn `appAccountToken = deviceId` |
| `stripe` | **tài khoản** | sau khi `stripeRegister(email:)` định danh email |

Check "đang có gói" — đọc `currentSubscriptions` của cả 2 khối (đã gói sẵn trong `isActive`):

```swift
var hasActive: Bool {
    !(sub.apple?.currentSubscriptions ?? []).isEmpty
        || !(sub.stripe?.currentSubscriptions ?? []).isEmpty
}
// Mỗi item: ưu tiên computedStatus / isCurrentlyActive (KHÔNG dùng status — có thể stale).
// Giá Stripe tính bằng cent (999 = $9.99). Item Apple: stripe_* = null/0, currency = null.
```

> ⚠️ **Khối `apple` yêu cầu `appAccountToken = deviceId` (UUID) khi mua IAP** qua StoreKit. Thiếu token này thì Midas không biết sub thuộc thiết bị nào → khối `apple` mãi rỗng. Sau khi mua, sub hiện khi webhook Apple→Midas ngấm (vài giây) — nếu `current()` chưa thấy ngay, retry sau ít giây.

> ⚠️ **`appleRegister(originalTransactionId:)` đã DEPRECATED** — không còn cần để `current()` thấy Apple sub; chỉ cần gắn `appAccountToken` lúc mua. Method vẫn còn để tương thích ngược.

Breaking từ phiên bản này: khối `apple` đổi từ shape cũ `{hasActiveSub, isFrozen, subscription}` sang cùng shape `stripe`. Chi tiết migrate xem [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md).

---

## 10. Error model + retry

`ApeError` cases caller có thể catch:

| Case | Khi nào | Action |
|---|---|---|
| `.invalidURL` | URL build từ config sai | Bug — log + fix config |
| `.encodingFailed` | JSONEncoder fail | Log payload |
| `.decodingFailed` | Response không khớp schema | Backend breaking change? |
| `.transport` | Timeout, mất mạng | Hiển thị retry (upload đã tự retry) |
| `.server(statusCode:, body:)` | Non-2xx không có error envelope | HTML / fallback page |
| `.api(statusCode:, errorCode:, message:, correlationId:)` | Non-2xx có `errorCode` chuẩn | Match `errorCode` — show error field |
| `.unauthorized(errorCode:)` | `ERR15` / `ERR109` | **Clear token + redirect login** |
| `.malformedStream` | SSE bị hỏng | Show error, đóng stream |
| `.cancelled` | Caller hủy task | Im lặng (user action) |
| `.backgroundSessionNotConfigured` | Gọi `backgroundUpload*` thiếu config | Set `backgroundSessionIdentifier` |
| `.unknown` | Trường hợp ngoài luồng | Log + investigate |

Auto retry-on-401: SDK detect `ERR108` (access expired) → gọi `tokenRefresher` → retry **đúng 1 lần**. Nếu refresher fail → throw lỗi gốc cho caller. `ERR15`/`ERR109` không retry, throw `.unauthorized` ngay.

`RetryPolicy` cho upload (transport + 5xx) giữ nguyên — `none` / `default (3 retries, exponential)` / `aggressive (5 retries)`.

---

## 11. Test

Mock URLSession qua `URLProtocol` — tham khảo `Tests/AperoServiceKitSwiftTests/MockURLProtocol.swift`:

```swift
let config = ApeConfig(
    appName: "Test",
    baseURL: URL(string: "https://example.com/v1")!,
    sessionConfiguration: makeMockSessionConfig()  // gắn MockURLProtocol
)
MockURLProtocol.responder = { req in
    let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
    return (resp, Data(jsonString.utf8))
}
let client = ApeClient(config: config)
```

Background upload **không** mock được qua `URLProtocol` — phải test trên device thật.

---

## 12. Mở rộng

Thêm endpoint mới — bắt buộc qua `HTTPClient` (đừng build `URLRequest` tự do):

1. Define request/response Codable trong `Models/`.
2. Trong service tương ứng (`AuthService` / `LearningService` / `UploadService`), build:
   ```swift
   let body = try JSONEncoder().encode(req)
   let endpoint = Endpoint(path: "your/path", method: .post, body: body)
   return try await http.sendUnwrapped(endpoint, decode: ResponseType.self)
   ```
3. Hoặc raw cho endpoint không follow envelope:
   ```swift
   return try await http.sendRaw(endpoint)   // raw Data
   try await http.send(endpoint, decode: ResponseType.self)  // decode thẳng (no unwrap)
   ```

Streaming endpoint mới → reuse `LearningSSEParser` pattern hoặc viết parser riêng dùng `http.bytes(for:)`.

## Tài liệu liên quan

- [docs/MOBILE_API_INTEGRATION_v2.md](docs/MOBILE_API_INTEGRATION_v2.md) — spec API đầy đủ (nguồn sự thật cho mọi endpoint).
- [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md) — migrate các thay đổi của phiên bản này.
- [docs/SDK_GUARD_EMPTY_QUIZ_NO_TALK.md](docs/SDK_GUARD_EMPTY_QUIZ_NO_TALK.md) — xử lý lesson không có quiz / user không nói.
- [docs/SDK_REPLAY_SELECTED_QUIZ_IDS.md](docs/SDK_REPLAY_SELECTED_QUIZ_IDS.md) — replay conversation đã kết thúc.
- [docs/Settings-FunnelFox-Email-Activation.md](docs/Settings-FunnelFox-Email-Activation.md) — luồng định danh email FunnelFox.
