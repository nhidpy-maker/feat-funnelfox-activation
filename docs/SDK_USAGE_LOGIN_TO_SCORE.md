# SDK Usage — Từ Login đến Score

Tài liệu này hướng dẫn **từng bước** cách iOS app dùng `AperoServiceKitSwift` để chạy một lesson hoàn chỉnh, từ đăng nhập tới khi nhận điểm. Mỗi bước nêu rõ:

- API SDK gọi (signature, input, output)
- Khi nào gọi / điều kiện tiên quyết
- Edge case + error code cần handle

> Mọi snippet đều dùng `let client: ApeClient` đã được khởi tạo (xem [INTEGRATION_GUIDE.md §2](INTEGRATION_GUIDE.md) cho cách khởi tạo). Đoạn ví dụ `import` chỉ ghi 1 lần ở đầu.

```swift
import AperoServiceKitSwift
```

---

## Bird's-eye view

```
┌──────────┐   ┌─────────┐   ┌────────────┐   ┌──────────────┐   ┌──────────┐   ┌─────────┐   ┌──────┐
│ 1. Login │ → │ 2. /me  │ → │ 3. Home    │ → │ 4. Onboarding│ → │ 5. Lesson│ → │ 6. Conv │ → │ 7. SSE│
│ /auth/login │ /auth/me │   │ dashboard  │   │  (1 lần)     │   │  list +  │   │ create  │   │stream │
└──────────┘   └─────────┘   └────────────┘   └──────────────┘   │  detail  │   └─────────┘   └───┬──┘
                                                                  └──────────┘                    │
                                                                                                  ▼
                                                                ┌─────────────┐   ┌──────────┐   ┌──────────┐
                                                                │ 10. Score   │ ← │ 9. Quiz  │ ← │ 8. Audio │
                                                                │ /score      │   │ eval loop│   │ (option) │
                                                                └─────────────┘   └──────────┘   └──────────┘
```

Các API có **thứ tự bắt buộc**:

1. `auth.login` phải xong → mới gọi được mọi endpoint khác (token mới có).
2. `learning.onboarding` chỉ gọi khi `user.onboardingCompletedAt == nil`.
3. `learning.createConversation` phải xong → mới có `conversationId` để stream/quiz/score.
4. Stream session (`learning.streamSession`) phải kết thúc với `flags.isFinished == true` → mới có quiz list.
5. `learning.quizDetail(quizId:)` **start timer per-quiz**; đừng gọi nếu chưa sẵn sàng cho user trả lời.
6. `learning.scoreLesson` chỉ gọi sau khi `quizEval` cuối cùng trả `allQuizCompleted == true`.

---

## Bước 1 — Login

```swift
let resp = try await client.auth.login(deviceId: deviceId)
// resp.accessToken, resp.refreshToken, resp.user
```

| Item | Giá trị |
|---|---|
| API | `POST /auth/login` |
| Auth | Không cần (no-auth) |
| Input | `deviceId: String` — vendor identifier hoặc UUID app tự sinh + persist |
| Output | `LoginResponse(accessToken, refreshToken, user: User)` |
| Side effect | SDK **tự** ghi access + refresh vào `ApeConfig.tokenStore` |

### Lấy `deviceId`

```swift
// Khuyến nghị: UUID gen 1 lần, lưu Keychain (sống lâu hơn UserDefaults khi user reinstall + restore).
let deviceId = KeychainStore.deviceId ?? {
    let new = UUID().uuidString
    KeychainStore.deviceId = new
    return new
}()
```

> Không dùng `UIDevice.current.identifierForVendor?.uuidString` trực tiếp — sẽ đổi khi user xoá hết app của vendor.

### Sau khi login

- SDK đã có token trong `tokenStore` → mọi call sau tự inject `Authorization: Bearer ...`.
- App nên **persist `refreshToken`** vào Keychain để lần mở app sau inject lại (xem [§Persist token](#persist-token)).

### Error có thể xảy ra

| Error | Khi nào | Xử lý |
|---|---|---|
| `ApeError.api(400, "ERR16", ...)` | `deviceId` rỗng/sai format | Sửa input |
| `ApeError.api(500, "ERR19", ...)` | Server lỗi | Retry sau 1–2s |
| `ApeError.transport(...)` | Mất mạng | Báo user reconnect |

---

## Bước 2 — Lấy full profile (`/auth/me`)

`/auth/login` trả "thin" user (chỉ field core). Để biết user đã onboarding chưa, có `learningPath` chưa, cần gọi `/auth/me`.

```swift
let me = try await client.auth.me()

if me.onboardingCompletedAt == nil {
    // → vào màn Onboarding (Bước 4)
} else {
    // → vào màn Home (Bước 3)
}
```

| Item | Giá trị |
|---|---|
| API | `GET /auth/me` |
| Auth | Bearer access token |
| Output | `User` (full — gồm `email`, `learningPath`, `weeklyLessonsCompleted`, `lwRequired`, ...) |

### Field quan trọng để route màn hình

| Field | Ý nghĩa |
|---|---|
| `onboardingCompletedAt: String?` | `nil` → chưa onboarding |
| `learningPath: UserLearningPath?` | Path AI đã sinh (gồm lesson list, checkpoint) |
| `lwRequired: Int?` | Số lesson/tuần cần để đạt deadline |
| `weeklyLessonsCompleted: Int?` | Đã hoàn thành tuần này (widget Target) |

---

## Bước 3 — Màn Home: Dashboard + Current Lesson

Trên home cần **2 call song song**:

```swift
async let dashboardTask = client.learning.dashboard(days: 7, period: .week)
async let currentTask   = client.learning.currentLesson()

let dashboard  = try await dashboardTask          // → Dashboard
let resume     = try await currentTask            // → Lesson?  (nil nếu chưa onboarding)
```

### `learning.dashboard`

| Item | Giá trị |
|---|---|
| API | `GET /learning/dashboard?days=&period=` |
| Input | `days: Int = 7`, `period: DashboardPeriod = .week` (`.week` / `.month`) |
| Output | `Dashboard` (status học, quality score chart, learning time chart, language profile) |

### `learning.currentLesson`

| Item | Giá trị |
|---|---|
| API | `GET /learning/current-lesson` |
| Output | `Lesson?` — lesson user đang/sắp học. `nil` khi chưa onboarding |

Dùng cho nút **Continue** ở home. Nếu `nil` → ẩn nút.

---

## Bước 4 — Onboarding (1 lần duy nhất)

Chỉ gọi khi `user.onboardingCompletedAt == nil`. Backend dùng input này để generate full learning path qua AI engine.

```swift
let path = try await client.learning.onboarding(
    OnboardingRequest(
        currentCEFR: .A1,         // bắt buộc
        l1Language: "vi",         // bắt buộc
        targetLanguage: "en",     // bắt buộc
        userName: "Minh",
        targetCEFR: .B1,
        topics: ["business", "travel"],
        deadlineWeeks: 12,
        studyDaysPerWeek: 5,
        lessonsPerWeek: 10
    )
)
// path.user, path.path, path.lessons, path.first3Details
```

| Item | Giá trị |
|---|---|
| API | `POST /learning/onboarding` |
| Bắt buộc | `currentCEFR`, `l1Language`, `targetLanguage` |
| Optional | `userName`, `age`, `targetCEFR`, `specificTarget`, `topics`, `deadlineWeeks`, `studyDaysPerWeek`, `lessonsPerWeek`, `persona`, `accent`, `feedbackStyle` |
| Output | `OnboardingResponse` (user profile mới, lesson list, checkpoint, `first3Details` chứa vocab/phrases/missions cho 3 lesson đầu) |

> **Lưu**: `first3Details` được pre-fetch để UI lesson 1–3 mở tức thời, không cần round-trip lại `lessonDetail`.

### Khi nào re-onboarding?

Khi user đổi mục tiêu / level: gọi lại `onboarding(...)` — server bump `pathVersion`. Mọi conversation cũ vẫn dùng được, nhưng path mới sẽ thay thế trong `/auth/me`.

---

## Bước 5 — Chọn lesson

### 5.1 List lesson (paginated)

```swift
let page = try await client.learning.listLessons(page: 1, limit: 10)
// page.data: [Lesson], page.total, page.page, page.limit
```

| Field `Lesson.status` | Hành vi UI |
|---|---|
| `.available` | Cho phép vào học |
| `.locked` | Disable. Vào sẽ bị `ApeError.api(403, "ERR107", ...)` |
| `.completed` | Có `lastScore` → show điểm + cho học lại |
| `.upcoming` | Sắp tới — disable, hiện preview |

Pagination: nếu `page.data.count + (page-1) * limit < page.total` → còn lesson, gọi `page+1`.

### 5.2 Lesson detail

```swift
let detail = try await client.learning.lessonDetail(id: chosenLesson.id)
// detail.intro, detail.timeTalk, detail.timeQuiz,
// detail.vocabulary, detail.phrases, detail.missions, detail.questions
```

| Item | Giá trị |
|---|---|
| API | `GET /learning/lessons/:id` |
| Output | `LessonDetail` |

> **Quan trọng (v2)**: `detail.questions` **rỗng** trước khi stream xong. Sau khi SSE phát `stream_end` với `isFinished: true`, gọi lại `lessonDetail` (hoặc `quizList`) sẽ thấy populate. Đừng dựa vào `questions` ở lần gọi đầu.

---

## Bước 6 — Tạo conversation

Trước khi stream phải có `conversationId`. Mỗi lần học = 1 conversation mới.

```swift
let conv = try await client.learning.createConversation(lessonId: detail.id)
let conversationId = conv.id
```

| Item | Giá trị |
|---|---|
| API | `POST /conversations` (HTTP 201) |
| Input | `lessonId: String` |
| Output | `CreateConversationResponse(id, title, lessonId, providerThreadId, ...)` |

> Có thể re-use 1 conversation cho **nhiều turn** trong cùng session. Không tạo conversation mới mỗi turn — chỉ tạo mới khi user "restart" lesson hoặc làm lại.

---

## Bước 7 — Stream session (SSE)

Đây là vòng lặp chính của lesson. AI gửi event qua SSE; client switch trên 7 loại event.

### 7.1 Turn mở đầu (opening)

Cả `message` lẫn `audioUrl` đều `nil` → server gửi greeting.

```swift
let stream = client.learning.streamSession(
    conversationId: conversationId,
    turn: SessionTurnRequest()           // mặc định: nil, nil
)

for try await event in stream {
    handle(event)
}
```

### 7.2 Switch theo event

```swift
@MainActor
func handle(_ event: LearningStreamEvent) {
    switch event {
    case .streamChunk(let content):
        currentBubble.append(content)               // append vào bubble đang vẽ

    case .lessonTurn(let payload):
        // AI turn complete + metadata
        currentBubble.text = payload.botText ?? currentBubble.text
        currentBubble.hint = payload.hint
        if !payload.flags.justCompleted.isEmpty {
            showMissionCompletedToast(payload.flags.justCompleted)
        }
        if let progress = payload.progress {
            progressBar.update(progress.completed, progress.total)
        }

    case .ttsReady(let audioUrl):
        audioPlayer.play(url: URL(string: audioUrl)!)   // audioUrl là FULL HTTPS

    case .ttsError, .ttsTimeout:
        // Non-fatal: text vẫn dùng được, chỉ thiếu audio
        break

    case .streamEnd(_, _, let isFinished, let selectedQuizIds, let reason):
        if isFinished {
            // Lesson done. Chuyển sang quiz screen với selectedQuizIds
            openQuizScreen(quizIds: selectedQuizIds)
        }
        if reason == "timeout" {
            showToast("Lesson hết giờ")
        }

    case .error(let message):
        showAlert(message)                          // fatal
    }
}
```

### 7.3 Turn user reply

#### Text only

```swift
let reply = SessionTurnRequest(message: "I want to order a coffee")
let stream = client.learning.streamSession(conversationId: conversationId, turn: reply)
```

#### Có audio (recommended cho speaking lesson)

```swift
// 1. Upload audio lên S3 (xem Bước 8)
let key = try await client.upload.uploadAudio(
    data: audioData,
    fileName: "rec-\(UUID().uuidString).m4a",
    contentType: "audio/mp4"
)

// 2. Gửi turn kèm key
let reply = SessionTurnRequest(message: transcription, audioUrl: key)
let stream = client.learning.streamSession(conversationId: conversationId, turn: reply)
```

> `audioUrl` truyền vào `SessionTurnRequest` là **S3 key** (vd `"audio/2026/05/abc.m4a"`), không phải full URL. Còn `audioUrl` SDK trả ra trong `.ttsReady` / `.streamEnd` lại là **full HTTPS URL** — đối xứng ngược.

### 7.4 Hủy stream

```swift
let task = Task {
    for try await event in stream { handle(event) }
}
// ... user thoát màn:
task.cancel()      // → continuation finish với ApeError.cancelled
```

Hoặc dùng closure API:

```swift
let token = client.learning.streamSession(
    conversationId: conversationId,
    turn: SessionTurnRequest(message: "hello"),
    onEvent: { event in /* ... */ },
    onComplete: { result in /* ... */ }
)
token.cancel()
```

Hoặc dùng Combine:

```swift
let cancellable = client.learning
    .streamSessionPublisher(conversationId: conversationId)
    .sink(receiveCompletion: { ... }, receiveValue: { event in ... })
```

### 7.5 Edge case stream

| Tình huống | Nhận biết | Xử lý |
|---|---|---|
| Session timeout (user idle) | `streamEnd(reason: "timeout", isFinished: true)` | Đi thẳng quiz hoặc back home |
| TTS lỗi | `ttsError` / `ttsTimeout` | Skip audio, vẫn show text |
| Stream rớt mạng | `ApeError.transport(...)` trong `catch` | Show retry, không tự retry SSE (mất state phía AI) |
| User huỷ | `ApeError.cancelled` | Im lặng, không show alert |

---

## Bước 8 — Upload audio (presigned URL)

Dùng khi user reply bằng giọng nói. SDK lo cả flow `presigned-url → PUT S3`.

```swift
let key = try await client.upload.uploadAudio(
    data: audioData,
    fileName: "rec-\(UUID().uuidString).m4a",
    contentType: "audio/mp4",
    onProgress: { fraction in
        // 0.0 → 1.0, gọi trên background queue — caller tự bridge UI
        await MainActor.run { progressView.progress = Float(fraction) }
    }
)
// → dùng `key` làm SessionTurnRequest.audioUrl
```

| Item | Giá trị |
|---|---|
| API (internal) | `GET /upload/presigned-url` → `PUT <s3-url>` |
| Auth | Bearer (chỉ cho presigned-url call); PUT S3 dùng signed URL, không cần auth header |
| Input | `data: Data`, `fileName: String`, `contentType: String`, `onProgress: ((Double) -> Void)?` |
| Output | `String` — S3 key dùng cho `SessionTurnRequest.audioUrl` |

### Upload từ file URL

```swift
let key = try await client.upload.uploadFile(
    fileURL: recordingURL,
    contentType: "audio/mp4"
)
```

### Content type mapping

| Encoder iOS | `contentType` |
|---|---|
| `.m4a` (AAC) | `"audio/mp4"` |
| `.mp3` | `"audio/mpeg"` |
| `.wav` | `"audio/wav"` |
| `.caf` | `"audio/x-caf"` |

### Background upload (optional)

Để upload tiếp khi app vào background (vd file lớn, mạng yếu), set `ApeConfig.backgroundSessionIdentifier` và wire AppDelegate hook (xem [INTEGRATION_GUIDE.md §3.2](INTEGRATION_GUIDE.md)). SDK sẽ dùng `URLSessionConfiguration.background(...)` cho upload S3.

---

## Bước 9 — Quiz eval loop

Sau khi `streamEnd.isFinished == true`, server đã chọn quiz cho user. Lấy list:

```swift
let quizzes = try await client.learning.quizList(conversationId: conversationId)
// [Question] — mỗi item có id, type (MCQ / READ_ALOUD / SENTENCE_BUILD), prompt, payload, quizTime
```

### 9.1 Loop từng quiz

```swift
for quiz in quizzes {
    // (1) start timer server-side cho quiz này
    let detail = try await client.learning.quizDetail(
        conversationId: conversationId,
        quizId: quiz.id
    )
    // detail.quizTime: Int? → giây user có để trả lời

    // (2) hiện UI theo type
    let answer: UserAnswer
    switch detail.payload {
    case .mcq(let options, _):
        let picked = await showMCQ(options: options, quizTime: detail.quizTime)
        answer = .index(picked)
    case .readAloud(let promptDisplay):
        let text = await showReadAloud(prompt: promptDisplay, quizTime: detail.quizTime)
        answer = .text(text)
    case .sentenceBuild(let wordGiven, _):
        let text = await showSentenceBuild(words: wordGiven, quizTime: detail.quizTime)
        answer = .text(text)
    case .unknown:
        continue    // type lạ → skip
    }

    // (3) submit
    let result = try await client.learning.quizEval(
        conversationId: conversationId,
        request: QuizEvalRequest(quizId: quiz.id, userAnswer: answer)
    )
    showScore(result.score, feedback: result.feedback)
    progressBar.update(result.quizCompleted, result.quizTotal)

    if result.allQuizCompleted {
        break        // → Bước 10
    }
}
```

### 9.2 Mapping `UserAnswer` theo `QuizType`

| `QuizType` | `UserAnswer` |
|---|---|
| `.mcq` | `.index(Int)` — index 0-based của option user chọn |
| `.readAloud` | `.text(String)` — transcription (hoặc text user gõ) |
| `.sentenceBuild` | `.text(String)` — câu user ghép từ `wordGiven` |

### 9.3 Edge case quiz

| Error | Nguyên nhân | Xử lý |
|---|---|---|
| `ApeError.api(408, "ERR105", ...)` từ `quizEval` | User trả lời quá `timeQuiz` | Hiện "Hết giờ", coi như sai, sang quiz kế |
| `ApeError.api(400, "ERR16", ...)` | `userAnswer` không match type (vd MCQ mà gửi text) | Bug code — kiểm tra mapping ở §9.2 |
| `quizDetail` gọi 2 lần cho cùng quizId | Timer **không reset** — vẫn đếm từ lần đầu | Cache `detail` thay vì gọi lại |

> **Đừng** gọi `quizDetail` cho mọi quiz một lượt rồi mới hiện UI — timer sẽ chạy ngay từ lần gọi, user mất giờ. Gọi lần lượt: 1 quizDetail → 1 UI → 1 quizEval → quiz kế.

---

## Bước 10 — Finalize: score lesson

Sau khi quiz cuối trả `allQuizCompleted == true`:

```swift
let score = try await client.learning.scoreLesson(conversationId: conversationId)
// score.scores: LessonScoreSummary (VScore, PScore, MScore, LScore)
// score.dims: DimensionScoreMap (D1..D6, mỗi D có subScores Da/Db/Dc)
// score.vocabScores, score.phraseScores, score.missionScores
// score.weakestDim, score.weakestSubDim, score.summary, score.topTip
```

| Item | Giá trị |
|---|---|
| API | `POST /learning/session/:convId/score` (HTTP 201) |
| Side effect | Server unlock lesson kế trong path, cập nhật `weeklyLessonsCompleted` |
| Output | `LessonScore` |

### Render result screen

```swift
ScoreCard(
    overall: score.scores,                    // 4 số chính
    dims: score.dims,                         // radar chart 6 dimension
    summary: score.summary,                   // 3–5 bullet
    tip: score.topTip                         // 1 dòng khuyến nghị
)

if let weakest = score.weakestSubDim {
    suggestNextLesson(focusOn: weakest)
}
```

### Sau khi score xong

- **Bắt buộc gọi lại** `learning.currentLesson()` và `learning.dashboard()` để refresh nút Continue + chart ở home.
- Optional: gọi `learning.lessonScoreHistory(lessonId:)` để show "lần trước" so sánh.

---

## Cross-cutting concerns

### Persist token <a name="persist-token"></a>

SDK chỉ giữ token trong RAM. App phải tự persist `refreshToken` và inject lại khi mở app:

```swift
// Sau login thành công:
KeychainStore.refreshToken = resp.refreshToken

// App launch:
let tokenStore = TokenStore(accessToken: nil,
                            refreshToken: KeychainStore.refreshToken)
let config = ApeConfig(..., tokenStore: tokenStore, tokenRefresher: { _ in
    let r = try await client.auth.refresh()
    KeychainStore.refreshToken = r.refreshToken     // update persist
    return (accessToken: r.accessToken, refreshToken: r.refreshToken)
})
```

> Access token KHÔNG cần persist — sẽ tự được lấy lại qua `refresh` ở call đầu tiên.

### Auto-refresh trong suốt session

Khi access expired (`ERR108`), SDK **tự** call `tokenRefresher` → retry request 1 lần. App không cần check expiry trước mỗi call. Nếu refresh fail → bubble `ApeError.api(401, "ERR108"/"ERR109", ...)` hoặc `.unauthorized(...)` — caller phải clear token + redirect login:

```swift
do {
    let detail = try await client.learning.lessonDetail(id: lessonId)
} catch ApeError.unauthorized, ApeError.api(401, _, _, _) {
    await client.auth.config.tokenStore.clear()    // hoặc giữ ref TokenStore riêng
    router.navigate(.login)
}
```

### Logout

```swift
try await client.auth.logout()
await tokenStore.clear()
KeychainStore.refreshToken = nil
```

### Background return → refresh timestamp

Nếu config có `timestampConfig`, sau khi app từ background về foreground nên gọi:

```swift
await client.refreshTimestamp()
```

→ tránh `ERR05` (signature expired do timestamp cũ quá 5 phút).

---

## Error reference (cho flow này)

| Code | HTTP | Khi gặp | Action |
|---|---|---|---|
| `ERR16` | 400 | Validation fail (sai input) | Sửa input, không retry |
| `ERR105` | 408 | Quiz timer expired | Coi như sai, sang quiz kế |
| `ERR107` | 403 | Vào lesson LOCKED | Disable nút, hiện điều kiện unlock |
| `ERR108` | 401 | Access token expired | SDK auto-refresh (nếu config) |
| `ERR109` | 401 | Token version mismatch | Clear + relogin |
| `ERR111` | 409 | Tạo conversation trùng | Dùng `id` trả về, không tạo mới |
| `ERR15` | 401 | Missing/malformed token | Relogin |
| `ERR17` | 408 | Request timeout | Retry sau 1–2s |
| `ERR18` | 429 | Rate limit | Backoff (đợi 5–10s) |
| `ERR19` | 500 | Server lỗi | Retry sau 2s, sau 3 lần thì báo user |

SDK throw `ApeError.api(statusCode, errorCode, message, correlationId)`. Pattern match qua `ApeErrorCode` enum:

```swift
do {
    _ = try await client.learning.quizEval(...)
} catch let ApeError.api(_, code, _, _) where code == ApeErrorCode.ERR105.rawValue {
    // quiz hết giờ
} catch let ApeError.api(_, code, _, _) where code == ApeErrorCode.ERR107.rawValue {
    // lesson locked
}
```

---

## Snippet đầy đủ (TL;DR)

```swift
// 0. Init (làm 1 lần lúc app launch)
let client: ApeClient = makeApeClient()

// 1. Login
let login = try await client.auth.login(deviceId: deviceId)
KeychainStore.refreshToken = login.refreshToken

// 2. Profile
let me = try await client.auth.me()

// 3+4. Onboarding (nếu cần)
if me.onboardingCompletedAt == nil {
    _ = try await client.learning.onboarding(
        OnboardingRequest(currentCEFR: .A1, l1Language: "vi", targetLanguage: "en")
    )
}

// 5. Pick lesson
let page = try await client.learning.listLessons(page: 1, limit: 10)
let lesson = page.data.first(where: { $0.status == .available })!
let detail = try await client.learning.lessonDetail(id: lesson.id)

// 6. Conversation
let conv = try await client.learning.createConversation(lessonId: detail.id)

// 7. Stream opening turn
for try await event in client.learning.streamSession(conversationId: conv.id) {
    // handle (xem §7.2)
}

// 8. Reply có audio
let key = try await client.upload.uploadAudio(
    data: audioData, fileName: "rec.m4a", contentType: "audio/mp4"
)
for try await event in client.learning.streamSession(
    conversationId: conv.id,
    turn: SessionTurnRequest(message: transcription, audioUrl: key)
) { /* handle */ }

// ... lặp turn cho tới streamEnd(isFinished: true)

// 9. Quiz loop
for quiz in try await client.learning.quizList(conversationId: conv.id) {
    _ = try await client.learning.quizDetail(conversationId: conv.id, quizId: quiz.id)
    let res = try await client.learning.quizEval(
        conversationId: conv.id,
        request: QuizEvalRequest(quizId: quiz.id, userAnswer: .index(0))
    )
    if res.allQuizCompleted { break }
}

// 10. Score
let score = try await client.learning.scoreLesson(conversationId: conv.id)
```

---

## Tham khảo

- [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) — cài đặt, config production, lifecycle, best practices kiến trúc app
- [MODULE_FLOW.md](MODULE_FLOW.md) — internal SDK (HTTPClient, retry, timestamp)
- [MOBILE_API_INTEGRATION_v2.md](MOBILE_API_INTEGRATION_v2.md) — spec backend từng endpoint
- Docstring inline trong `Sources/AperoServiceKitSwift/Core/*.swift` — chi tiết per-method
