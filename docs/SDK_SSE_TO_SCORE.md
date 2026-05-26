# SDK Detail — SSE Session → Quiz → Score

Tài liệu chi tiết cho dev app triển khai luồng "speaking với bot qua SSE → làm quiz → chấm điểm" bằng `AperoServiceKitSwift`. Bắt đầu từ điểm đã có `conversationId`, kết thúc khi nhận `LessonScore`.

> Prerequisite: đã login + tạo conversation. Xem [SDK_USAGE_LOGIN_TO_SCORE.md](SDK_USAGE_LOGIN_TO_SCORE.md) §1–6 nếu cần.

---

## State machine tổng quát

```
                                    ┌──────────────────────────────┐
                                    │  SSE turn 0 (opening)        │
                                    │  body: {} (message=audioUrl=nil)│
                                    └────────────┬─────────────────┘
                                                 ▼
       ┌─────────────────────────────────────────────────────────────┐
       │  Bot phản hồi: stream_chunk × N → lesson_turn → tts_ready   │
       │                ↓                                            │
       │              stream_end (isFinished=false)                  │
       └────────────────────────────┬────────────────────────────────┘
                                    ▼
                          ┌────────────────────┐
                          │ User reply (turn N)│ ──┐
                          │  message ± audioUrl│   │ loop
                          └─────────┬──────────┘   │
                                    ▼              │
       ┌─────────────────────────────────────────────────────────┐
       │  Bot phản hồi tương tự ... → stream_end                 │──┘ (nếu isFinished=false)
       └────────────────────────────┬────────────────────────────┘
                                    │ stream_end.isFinished == true
                                    ▼
                          ┌────────────────────┐
                          │ quizList(conv.id)  │  → [Question]
                          └─────────┬──────────┘
                                    ▼
       ┌──────────────────────────────────────────────────────────┐
       │ for each quiz:                                           │
       │   quizDetail(conv.id, quiz.id)  ← START timer            │
       │   show UI theo QuizType (MCQ / READ_ALOUD / SENTENCE_BUILD)│
       │   quizEval(conv.id, request)                             │
       │   if allQuizCompleted: break                             │
       └────────────────────────────┬─────────────────────────────┘
                                    ▼
                          ┌────────────────────┐
                          │ scoreLesson(conv.id)│  → LessonScore
                          └────────────────────┘
```

---

## Phần 1 — SSE Streaming

### 1.1 API & body request

```swift
public func streamSession(
    conversationId: String,
    turn: SessionTurnRequest = SessionTurnRequest()
) -> AsyncThrowingStream<LearningStreamEvent, Error>
```

| Item | Giá trị |
|---|---|
| HTTP | `POST /learning/session/:conversationId` |
| Response | SSE — `Accept: text/event-stream` (SDK tự set) |
| Timeout | `streamTimeoutInterval` (default 300s, override qua `ApeConfig`) |

**Body chỉ có 2 field**:

```swift
public struct SessionTurnRequest: Codable, Sendable, Equatable {
    public let message: String?
    public let audioUrl: String?
}
```

| Turn | `message` | `audioUrl` | Khi nào dùng |
|---|---|---|---|
| **Opening** | `nil` | `nil` | Bot mở lesson (turn đầu tiên) |
| **Text reply** | `"câu trả lời"` | `nil` | Lesson không speaking, hoặc fallback nhập tay |
| **Audio reply** | `nil` | `"<S3 key>"` | Speaking thuần — server tự ASR |
| **Hybrid** | `"câu trả lời"` | `"<S3 key>"` | **Recommended** cho speaking — gửi cả 2 nếu client có ASR local (giảm latency phía server) |

> `audioUrl` request là **S3 key** (vd `"audio/2026/05/22/abc.m4a"`), không phải full URL. Lấy key từ `client.upload.uploadAudio(...)` hoặc `uploadFile(...)`.

### 1.2 Bảy loại event SSE

SDK parse JSON server gửi (`type` discriminator) → typed `LearningStreamEvent`:

```swift
public enum LearningStreamEvent: Sendable, Equatable {
    case streamChunk(content: String)
    case lessonTurn(LessonTurnPayload)
    case ttsReady(audioUrl: String)
    case ttsError(code: String, reason: String, retryable: Bool)
    case ttsTimeout(code: String, reason: String, retryable: Bool)
    case streamEnd(text: String?, audioUrl: String?,
                   isFinished: Bool, selectedQuizIds: [String], reason: String?)
    case error(message: String)
}
```

Event type không nhận diện được sẽ **skip** (forward-compat — server có thể thêm event mới).

### 1.3 Trật tự event trong 1 bot turn

```
[stream_chunk × N]   ─── text streaming dần (append vào bubble)
      ↓
lesson_turn           ─── bot turn complete + metadata (botText, hint, flags, npcLines, ...)
      ↓
tts_ready             ─── audio URL sẵn (full HTTPS, dùng trực tiếp)
      ↓ (hoặc tts_error / tts_timeout — non-fatal)
stream_end            ─── kết thúc turn. isFinished=false → còn turn; =true → mở quiz
```

Một số lưu ý:

- `lesson_turn.botText` chứa **full text** sau khi gộp các `stream_chunk`. Nếu bạn không cần streaming UI, có thể bỏ qua `streamChunk` và chỉ dùng `botText`.
- `tts_ready` có thể đến **sau hoặc song song** với `lesson_turn` — TTS chạy parallel ở server. Đừng block render text đợi audio.
- `tts_error` / `tts_timeout` **không fatal**: vẫn có text, chỉ thiếu audio. Đừng đóng stream.

### 1.4 `LessonTurnPayload` chi tiết

```swift
public struct LessonTurnPayload: Codable, Sendable, Equatable {
    public let botText: String?              // full text của turn (sau khi gộp chunk)
    public let situation: String?            // mô tả tình huống (vd: "ở quán cafe")
    public let npcLines: [NpcLine]           // diễn xuất NPC (emotion, action, pace, emphasis)
    public let correction: String?           // sửa lỗi cho câu user trước đó (nullable)
    public let hint: String?                 // gợi ý cho user reply tiếp (nullable)
    public let displayMissions: [String]     // mission IDs đang show ở UI
    public let flags: LessonTurnFlags        // isFinished, missionMoment, justCompleted
    public let progress: LessonTurnProgress? // {completed, total} mission
    public let selectedQuizIds: [String]     // quiz IDs (chỉ populate ở terminal turn)
    public let phase: String?                // hiện tại = "lesson"
    public let reason: String?               // = "timeout" nếu lesson hết giờ talk
}
```

#### 2 variant của `lesson_turn`

| Variant | Đặc điểm | Nhận biết |
|---|---|---|
| **Bot-turn thường** | Đủ `botText`, `npcLines`, `hint`, `progress`, ... | `flags.isFinished == false` |
| **Terminal turn** | Chỉ có `flags.isFinished=true`, `selectedQuizIds`, `reason` — các field khác null/empty | `flags.isFinished == true` hoặc `reason != nil` |

#### `LessonTurnFlags`

```swift
public struct LessonTurnFlags: Codable, Sendable, Equatable {
    public let isFinished: Bool
    public let missionMoment: Bool           // turn này có moment đặc biệt cần highlight UI
    public let justCompleted: [String]       // mission IDs VỪA hoàn thành ở turn này
}
```

`justCompleted` là **array mission ID** (rỗng `[]` khi chưa có cái nào complete). Trước đây có doc ghi là Bool — sai. Hiện tại array.

### 1.5 Code mẫu xử lý event đầy đủ

```swift
@MainActor
final class LessonStreamViewModel: ObservableObject {

    @Published var bubbles: [ChatBubble] = []
    @Published var progress: (completed: Int, total: Int) = (0, 0)
    @Published var hint: String?
    @Published var isFinished = false
    @Published var quizIds: [String] = []
    @Published var error: String?

    private let client: ApeClient
    private let conversationId: String
    private var streamTask: Task<Void, Never>?
    private var currentBotBubble: ChatBubble?

    init(client: ApeClient, conversationId: String) {
        self.client = client
        self.conversationId = conversationId
    }

    func openingTurn() {
        run(turn: SessionTurnRequest())     // message=nil, audioUrl=nil
    }

    func replyText(_ text: String) {
        bubbles.append(ChatBubble.user(text: text))
        run(turn: SessionTurnRequest(message: text))
    }

    func replyAudio(audioData: Data, transcription: String?) async {
        do {
            let key = try await client.upload.uploadAudio(
                data: audioData,
                fileName: "rec-\(UUID().uuidString).m4a",
                contentType: "audio/mp4"
            )
            if let transcription {
                bubbles.append(ChatBubble.user(text: transcription, audioKey: key))
            }
            run(turn: SessionTurnRequest(message: transcription, audioUrl: key))
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func run(turn: SessionTurnRequest) {
        streamTask?.cancel()                // hủy stream cũ nếu có
        currentBotBubble = ChatBubble.bot()
        bubbles.append(currentBotBubble!)

        streamTask = Task {
            do {
                for try await event in client.learning.streamSession(
                    conversationId: conversationId, turn: turn
                ) {
                    handle(event)
                }
            } catch ApeError.cancelled {
                // user thoát — bỏ qua
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func handle(_ event: LearningStreamEvent) {
        switch event {

        case .streamChunk(let content):
            currentBotBubble?.text += content

        case .lessonTurn(let payload):
            if let text = payload.botText { currentBotBubble?.text = text }
            hint = payload.hint
            if let p = payload.progress { progress = (p.completed, p.total) }
            if !payload.flags.justCompleted.isEmpty {
                Haptics.success()
                showCompletedMissions(ids: payload.flags.justCompleted)
            }

        case .ttsReady(let audioUrl):
            currentBotBubble?.audioUrl = audioUrl
            AudioPlayer.shared.play(URL(string: audioUrl)!)

        case .ttsError(_, let reason, _), .ttsTimeout(_, let reason, _):
            currentBotBubble?.ttsFailed = true
            print("[TTS non-fatal]", reason)

        case .streamEnd(_, _, let isFinished, let selectedQuizIds, let reason):
            self.isFinished = isFinished
            if isFinished {
                quizIds = selectedQuizIds       // → mở quiz screen
            }
            if reason == "timeout" {
                Toast.show("Lesson hết giờ — chuyển sang quiz")
            }

        case .error(let message):
            self.error = message
        }
    }

    func cancel() {
        streamTask?.cancel()
    }
}
```

### 1.6 Ba kiểu API streaming

#### Async/await (recommended)

```swift
let task = Task {
    do {
        for try await event in client.learning.streamSession(
            conversationId: conv.id,
            turn: SessionTurnRequest(message: "hello")
        ) {
            handle(event)
        }
    } catch ApeError.cancelled {
        // user huỷ — silent
    } catch {
        showError(error)
    }
}
// Cancel:
task.cancel()
```

#### Closure

```swift
let token = client.learning.streamSession(
    conversationId: conv.id,
    turn: SessionTurnRequest(message: "hello"),
    onEvent: { event in handle(event) },
    onComplete: { result in
        if case .failure(let error) = result { showError(error) }
    }
)
// Cancel:
token.cancel()
```

#### Combine

```swift
import Combine

var cancellables = Set<AnyCancellable>()

client.learning
    .streamSessionPublisher(
        conversationId: conv.id,
        turn: SessionTurnRequest(message: "hello")
    )
    .receive(on: DispatchQueue.main)
    .sink(
        receiveCompletion: { completion in
            if case .failure(let err) = completion { showError(err) }
        },
        receiveValue: { event in handle(event) }
    )
    .store(in: &cancellables)
```

> Cancel subscription (`cancellables.removeAll()` hoặc `.cancel()`) sẽ tự cancel stream.

### 1.7 Cancellation đúng cách

| Pattern | Hệ quả |
|---|---|
| `task.cancel()` | Continuation finish với `ApeError.cancelled`. Underlying URLSession task cancel. |
| `token.cancel()` (closure API) | Như trên. |
| Drop subscription (Combine) | Như trên (qua `handleEvents(receiveCancel:)`). |
| Deinit ViewModel mà không cancel | `Task` vẫn chạy nền → leak. **Luôn cancel ở `deinit`** hoặc `onDisappear`. |

```swift
@MainActor
final class VM: ObservableObject {
    private var streamTask: Task<Void, Never>?

    func startStream() { streamTask = Task { ... } }
    deinit { streamTask?.cancel() }
}
```

Trong SwiftUI:

```swift
.task(id: conversationId) {            // tự cancel khi view disappear / id đổi
    for try await event in stream { ... }
}
```

### 1.8 Multi-turn loop — pattern

```swift
// Khi user gửi reply mới, hủy stream cũ rồi mở stream mới
func sendReply(_ text: String) {
    previousStreamTask?.cancel()
    previousStreamTask = Task {
        for try await event in client.learning.streamSession(
            conversationId: conv.id,
            turn: SessionTurnRequest(message: text)
        ) {
            handle(event)
            if case .streamEnd(_, _, true, let ids, _) = event {
                // → chuyển quiz screen
                await MainActor.run { openQuiz(ids: ids) }
            }
        }
    }
}
```

> **Quan trọng**: mỗi turn = 1 `streamSession(...)` mới. Không gọi 2 stream song song trên cùng `conversationId` (server reject).

### 1.9 Edge case SSE

| Tình huống | Biểu hiện | Xử lý |
|---|---|---|
| Lesson hết giờ talk | `streamEnd(reason: "timeout", isFinished: true)` | Đi thẳng quiz screen, show toast "hết giờ" |
| TTS lỗi | `.ttsError` / `.ttsTimeout` | Mark `bubble.ttsFailed = true`, vẫn hiện text |
| User huỷ | `ApeError.cancelled` | Silent |
| Mạng rớt giữa stream | `ApeError.transport(...)` ở `catch` | Show retry button — **không tự retry** (mất state phía AI) |
| Parse JSON fail | `ApeError.malformedStream(reason:)` | Bug backend — báo dev BE, đóng stream |
| Conversation chưa tạo | `ApeError.api(404, ...)` | Tạo conversation trước rồi mới stream |

### 1.10 KHÔNG cần gửi gì (SDK tự lo)

- `conversationId` → đã trong path URL
- `Authorization: Bearer ...` → SDK đọc từ `tokenStore`
- `Accept: text/event-stream` → SDK set khi streaming
- `x-api-timestamp` / `x-api-signature` / `x-api-key` / `App-name` / `x-api-bundleid` → SDK inject từ `ApeConfig`
- Lịch sử turn trước → server giữ context theo `conversationId`

---

## Phần 2 — Chuyển sang Quiz

### 2.1 Trigger điều kiện

Khi event cuối có **một trong các điều kiện**:

```swift
case .streamEnd(_, _, isFinished: true, let selectedQuizIds, _):
    // → mở quiz screen
```

Hoặc tương đương từ `lesson_turn`:

```swift
case .lessonTurn(let p) where p.flags.isFinished:
    // p.selectedQuizIds = ID list cần làm
```

Cả 2 nguồn đều populate `selectedQuizIds`. Dùng `streamEnd` là ổn định nhất (server luôn gửi sau cùng).

### 2.2 Lấy quiz list

`selectedQuizIds` chỉ có ID. Để có **full Question** (type, prompt, payload, quizTime) — gọi:

```swift
let quizzes: [Question] = try await client.learning.quizList(
    conversationId: conv.id
)
```

| Item | Giá trị |
|---|---|
| API | `GET /learning/session/:conversationId/quizzes` |
| Output | `[Question]` — khớp 1:1 với `selectedQuizIds`, đúng thứ tự server muốn user làm |

### 2.3 Cấu trúc `Question`

```swift
public struct Question: Sendable, Equatable {
    public let id: String           // = quiz ref (vd "quiz.001")
    public let type: QuizType       // .mcq / .readAloud / .sentenceBuild
    public let order: Int?
    public let prompt: String?      // MCQ luôn có; READ_ALOUD/SENTENCE_BUILD thường nil
    public let quizTime: Int?       // giây user có để trả lời (per-quiz timer)
    public let payload: QuizPayload // polymorphic theo type
}

public enum QuizPayload: Sendable, Equatable {
    case mcq(options: [String], correctIndex: Int)
    case readAloud(promptDisplay: String)
    case sentenceBuild(wordGiven: [String], examples: [String])
    case unknown
}
```

> `correctIndex` server trả về **chỉ để render result** sau khi eval; **đừng** so sánh client-side rồi tự cho điểm — quiz-eval là single source of truth (server có thể chấm theo logic phức tạp hơn).

---

## Phần 3 — Quiz Loop

### 3.1 ⚠️ Bắt buộc gọi đôi: `quizDetail` + `quizEval`

```swift
for quiz in quizzes {

    // (1) MUST CALL — server start timer per-quiz khi nhận GET này
    let detail = try await client.learning.quizDetail(
        conversationId: conv.id,
        quizId: quiz.id
    )

    // (2) Show UI, đợi user trả lời (trong quizTime giây)
    let answer = await showQuizUI(detail)

    // (3) Submit
    let result = try await client.learning.quizEval(
        conversationId: conv.id,
        request: QuizEvalRequest(quizId: quiz.id, userAnswer: answer)
    )

    showFeedback(result)
    if result.allQuizCompleted { break }
}
```

**Nếu skip `quizDetail`** → `quizEval` trả `ApeError.api(400, "ERR100", "Quiz not started", ...)`.

**Nếu gọi `quizDetail` 2 lần cho cùng quizId** → timer KHÔNG reset, vẫn đếm từ lần đầu. Cache `detail` local thay vì gọi lại.

> **Đừng** pre-fetch `quizDetail` cho cả list ngay một lượt — timer tất cả quiz sẽ chạy ngay từ lúc đó, user mất giờ. Pattern đúng: 1 quizDetail → 1 UI → 1 quizEval → quiz kế.

### 3.2 Mapping `UserAnswer` theo `QuizType`

```swift
public enum UserAnswer: Sendable, Equatable, Codable {
    case index(Int)      // 0-based
    case text(String)
}
```

| `QuizType` | `UserAnswer` cần build | Ví dụ |
|---|---|---|
| `.mcq` | `.index(Int)` — index 0-based của option user chọn | `.index(2)` |
| `.readAloud` | `.text(String)` — transcription giọng đọc | `.text("I would like a latte please.")` |
| `.sentenceBuild` | `.text(String)` — câu user ghép từ `wordGiven` | `.text("I want to go home")` |

Helper build answer:

```swift
func makeAnswer(for detail: Question, mcqIndex: Int? = nil, text: String? = nil) -> UserAnswer {
    switch detail.type {
    case .mcq:           return .index(mcqIndex ?? 0)
    case .readAloud:     return .text(text ?? "")
    case .sentenceBuild: return .text(text ?? "")
    }
}
```

### 3.3 Quiz UI flow theo type

#### MCQ

```swift
case .mcq(let options, _):
    let picked = await presentMCQ(options: options, timeLimit: detail.quizTime)
    answer = .index(picked)
```

UI: list 4 button. Timer countdown bằng `detail.quizTime`. Nếu hết giờ → tự submit `.index(-1)` hoặc skip (server sẽ trả `ERR105`).

#### READ_ALOUD

```swift
case .readAloud(let promptDisplay):
    // 1. Hiện `promptDisplay` cho user đọc
    // 2. Record audio
    let audioData = await recordAudio(timeLimit: detail.quizTime)
    // 3. ASR local (Speech framework) hoặc upload audio → server STT
    let transcription = await transcribe(audioData)
    answer = .text(transcription)
```

> Quiz READ_ALOUD không upload audio qua presigned URL — chỉ gửi text. Server chấm độ chính xác text-vs-promptDisplay (chứ không phải pronunciation từ audio).

#### SENTENCE_BUILD

```swift
case .sentenceBuild(let wordGiven, let examples):
    // wordGiven: shuffled chips user kéo thả
    // examples: optional, có thể show "ví dụ câu đúng" sau khi user submit
    let sentence = await presentChipsBuilder(words: wordGiven, timeLimit: detail.quizTime)
    answer = .text(sentence)
```

### 3.4 Per-quiz timer

```swift
detail.quizTime  // Int? — giây
```

Khi nhận `detail`:

```swift
let timer = Task {
    try await Task.sleep(nanoseconds: UInt64(detail.quizTime ?? 30) * 1_000_000_000)
    if !submitted { autoSubmit() }   // hoặc show "hết giờ"
}
// sau khi user submit:
timer.cancel()
```

> Nếu user trả lời quá giờ → `quizEval` trả `ApeError.api(408, "ERR105", ...)`. Coi như sai, không hiển thị score, sang quiz kế.

### 3.5 Response `QuizEvalResponse`

```swift
public struct QuizEvalResponse: Codable, Sendable, Equatable {
    public let quizId: String
    public let quizType: QuizType
    public let score: Double            // điểm quiz này (0..100 thường)
    public let feedback: String?        // text giải thích (có thể nil)
    public let quizCompleted: Int       // đã làm / total
    public let quizTotal: Int
    public let allQuizCompleted: Bool   // ← điều kiện break loop
}
```

UI render sau mỗi eval:

```swift
showResultPopup(
    correct: result.score > 50,
    score: result.score,
    feedback: result.feedback ?? "",
    progress: "\(result.quizCompleted) / \(result.quizTotal)"
)
```

### 3.6 Loop có cancellation

```swift
@MainActor
final class QuizViewModel: ObservableObject {

    @Published var current: Question?
    @Published var progress: String = "0 / 0"
    @Published var phase: Phase = .loading

    enum Phase { case loading, answering(Question), result(QuizEvalResponse), done(allCompleted: Bool) }

    private let client: ApeClient
    private let conversationId: String
    private var runTask: Task<Void, Never>?

    init(client: ApeClient, conversationId: String) {
        self.client = client
        self.conversationId = conversationId
    }

    func start() {
        runTask = Task {
            do {
                let quizzes = try await client.learning.quizList(conversationId: conversationId)
                for quiz in quizzes {
                    let detail = try await client.learning.quizDetail(
                        conversationId: conversationId, quizId: quiz.id
                    )
                    phase = .answering(detail)
                    let answer = await awaitAnswer()        // suspend đợi user

                    let result = try await client.learning.quizEval(
                        conversationId: conversationId,
                        request: QuizEvalRequest(quizId: detail.id, userAnswer: answer)
                    )
                    progress = "\(result.quizCompleted) / \(result.quizTotal)"
                    phase = .result(result)
                    await awaitContinue()                   // suspend đợi user bấm "Next"

                    if result.allQuizCompleted {
                        phase = .done(allCompleted: true)
                        return
                    }
                }
            } catch {
                showError(error)
            }
        }
    }

    func cancel() { runTask?.cancel() }
}
```

### 3.7 Edge case quiz

| Error | HTTP | Khi nào | Xử lý |
|---|---|---|---|
| `ApeError.api(_, "ERR100", ...)` | 400 | Skip `quizDetail`, gọi thẳng `quizEval` | Bug code — luôn gọi `quizDetail` trước |
| `ApeError.api(_, "ERR105", ...)` | 408 | `quizEval` sau `quizTime` | Coi như sai, sang quiz kế |
| `ApeError.api(_, "ERR16", ...)` | 400 | `userAnswer` không match `quizType` (gửi `.text` cho MCQ) | Bug code — kiểm tra mapping ở §3.2 |
| `ApeError.api(_, "ERR111", ...)` | 409 | `quizEval` 2 lần cho cùng quizId | Lưu cờ "submitted" client-side |

---

## Phần 4 — Finalize Score

### 4.1 Trigger

Khi `quizEval` cuối cùng trả `allQuizCompleted == true`:

```swift
let score = try await client.learning.scoreLesson(conversationId: conv.id)
```

| Item | Giá trị |
|---|---|
| API | `POST /learning/session/:conversationId/score` (HTTP 201, body rỗng) |
| Side effect | Server unlock lesson kế trong path; bump `weeklyLessonsCompleted` |
| Output | `LessonScore` |

### 4.2 Cấu trúc `LessonScore`

```swift
public struct LessonScore: Codable, Sendable, Equatable {
    public let lessonId: String                       // ⚠️ thực ra là lessonRef (vd "lesson.037")
    public let scores: LessonScoreSummary             // VScore / PScore / MScore / LScore
    public let dims: DimensionScoreMap                // D1..D6, mỗi D có subScores
    public let vocabScores: [String: Double]          // theo vocab ID
    public let phraseScores: [String: Double]         // theo phrase ID
    public let missionScores: [String: Double]        // theo mission ID
    public let weakestDim: String?                    // vd "D4"
    public let weakestSubDim: String?                 // vd "D4a"
    public let summary: [String]                      // 3–5 bullet đánh giá
    public let topTip: String?                        // 1 dòng khuyến nghị
}
```

#### 4 score chính (`LessonScoreSummary`)

```swift
public struct LessonScoreSummary: Codable, Sendable, Equatable {
    public let vScore: Double  // Vocabulary (V)
    public let pScore: Double  // Phrase (P)
    public let mScore: Double  // Mission (M)
    public let lScore: Double  // Language overall (L) — composite
}
```

> Tất cả `Double`, không phải `Int` — server có thể trả `83.33`, `69.17`.

#### 6 dimension (`DimensionScoreMap`)

Mỗi `D1`..`D6` là 1 `DimensionScore`:

```swift
public struct DimensionScore: Sendable, Equatable {
    public let score: Double                  // điểm tổng dim
    public let subScores: [String: Double]    // sub-dimension
}
```

Sub-dimension map theo dim:

| Dim | Tên | Sub-scores |
|---|---|---|
| D1 | Pronunciation | `D1a`, `D1b`, `D1c` |
| D2 | Fluency | `D2a`, `D2b`, `D2c` |
| D3 | Grammar | `D3a`, `D3b` |
| D4 | Vocabulary | `D4a`, `D4b` |
| D5 | Task completion | `D5a`, `D5b` |
| D6 | Register / tone | `D6a`, `D6b` |

### 4.3 Render result screen

```swift
ScoreCardView(
    main: score.scores,
    dims: score.dims,
    weakest: score.weakestSubDim,
    summary: score.summary,
    tip: score.topTip
)

// Radar chart cho 6 dim
RadarChart(values: [
    score.dims.d1.score, score.dims.d2.score, score.dims.d3.score,
    score.dims.d4.score, score.dims.d5.score, score.dims.d6.score
])

// Bullet summary
ForEach(score.summary, id: \.self) { bullet in Text("• \(bullet)") }

// Top tip
if let tip = score.topTip { Text(tip).bold() }

// Suggest lesson tiếp theo dựa trên weakest
if let weak = score.weakestSubDim {
    Button("Tiếp tục với bài luyện \(weak)") { suggestNextLesson(focusOn: weak) }
}
```

### 4.4 Sau khi score xong

**Bắt buộc**:
1. Refresh home: `learning.dashboard()` + `learning.currentLesson()` — để chart + nút Continue update.
2. Refresh lesson list: `learning.listLessons()` — lesson vừa làm sẽ chuyển sang `.completed`, lesson kế từ `.upcoming` → `.available`.

**Optional**:
- `learning.lessonScoreHistory(lessonId:)` — show "lần trước" cùng lesson để so sánh.
- Cache `LessonScore` local để hiển thị offline ở "My results".

```swift
Task {
    let score = try await client.learning.scoreLesson(conversationId: conv.id)
    showResultScreen(score)

    // refresh ngầm
    Task.detached {
        async let _ = client.learning.dashboard()
        async let _ = client.learning.currentLesson()
    }
}
```

### 4.5 Edge case score

| Error | Khi nào | Xử lý |
|---|---|---|
| `ApeError.api(409, "ERR111", ...)` | Gọi `scoreLesson` 2 lần cho cùng conversation | Server idempotent — cache result từ lần đầu, hoặc fetch lại từ `lessonScoreHistory` |
| `ApeError.api(400, "ERR100", ...)` | Chưa làm hết quiz, gọi score sớm | Quay lại quiz loop — check `allQuizCompleted` trước khi gọi |
| `ApeError.api(404, ...)` | `conversationId` invalid hoặc thuộc user khác | Bug code |

---

## Phần 5 — Full sample (ViewModel hoàn chỉnh)

```swift
import Foundation
import AperoServiceKitSwift

@MainActor
final class LessonSessionCoordinator: ObservableObject {

    // Phase machine — SwiftUI bind vào để switch view
    enum Phase: Equatable {
        case streaming                          // SSE đang chạy
        case quizzing(current: Question)
        case quizResult(QuizEvalResponse)
        case scoring                            // đang gọi POST /score
        case done(LessonScore)
        case error(String)
    }

    @Published private(set) var phase: Phase = .streaming
    @Published private(set) var bubbles: [ChatBubble] = []

    private let client: ApeClient
    private let conversationId: String
    private var streamTask: Task<Void, Never>?
    private var quizLoopTask: Task<Void, Never>?

    init(client: ApeClient, conversationId: String) {
        self.client = client
        self.conversationId = conversationId
    }

    // MARK: - SSE

    func startSession() {
        runStream(turn: SessionTurnRequest())   // opening
    }

    func sendReply(text: String, audioKey: String? = nil) {
        bubbles.append(.user(text: text, audioKey: audioKey))
        runStream(turn: SessionTurnRequest(message: text, audioUrl: audioKey))
    }

    private func runStream(turn: SessionTurnRequest) {
        streamTask?.cancel()
        var botBubble = ChatBubble.bot()
        bubbles.append(botBubble)

        streamTask = Task { [weak self] in
            guard let self else { return }
            do {
                for try await event in client.learning.streamSession(
                    conversationId: conversationId, turn: turn
                ) {
                    self.handle(event, into: &botBubble)
                }
            } catch ApeError.cancelled {
                // silent
            } catch {
                self.phase = .error(error.localizedDescription)
            }
        }
    }

    private func handle(_ event: LearningStreamEvent, into bubble: inout ChatBubble) {
        switch event {
        case .streamChunk(let c):
            bubble.text += c
            bubbles[bubbles.count - 1] = bubble

        case .lessonTurn(let p):
            if let t = p.botText { bubble.text = t }
            bubble.hint = p.hint
            bubbles[bubbles.count - 1] = bubble

        case .ttsReady(let url):
            bubble.audioUrl = url
            bubbles[bubbles.count - 1] = bubble
            AudioPlayer.shared.play(URL(string: url)!)

        case .ttsError, .ttsTimeout:
            bubble.ttsFailed = true
            bubbles[bubbles.count - 1] = bubble

        case .streamEnd(_, _, let isFinished, _, _):
            if isFinished {
                startQuizLoop()
            }

        case .error(let msg):
            phase = .error(msg)
        }
    }

    // MARK: - Quiz

    private func startQuizLoop() {
        quizLoopTask = Task {
            do {
                let quizzes = try await client.learning.quizList(conversationId: conversationId)
                for quiz in quizzes {
                    let detail = try await client.learning.quizDetail(
                        conversationId: conversationId, quizId: quiz.id
                    )
                    phase = .quizzing(current: detail)
                    let answer = await waitForUserAnswer()

                    do {
                        let result = try await client.learning.quizEval(
                            conversationId: conversationId,
                            request: QuizEvalRequest(quizId: detail.id, userAnswer: answer)
                        )
                        phase = .quizResult(result)
                        await waitForUserContinue()

                        if result.allQuizCompleted { break }
                    } catch let ApeError.api(_, code, _, _) where code == ApeErrorCode.ERR105.rawValue {
                        // Quiz hết giờ — coi như fail, sang quiz kế
                        continue
                    }
                }
                await finalizeScore()
            } catch {
                phase = .error(error.localizedDescription)
            }
        }
    }

    private var answerContinuation: CheckedContinuation<UserAnswer, Never>?
    private var continueContinuation: CheckedContinuation<Void, Never>?

    func submitAnswer(_ a: UserAnswer) { answerContinuation?.resume(returning: a); answerContinuation = nil }
    func tapContinue() { continueContinuation?.resume(); continueContinuation = nil }

    private func waitForUserAnswer() async -> UserAnswer {
        await withCheckedContinuation { c in answerContinuation = c }
    }
    private func waitForUserContinue() async {
        await withCheckedContinuation { c in continueContinuation = c }
    }

    // MARK: - Score

    private func finalizeScore() async {
        phase = .scoring
        do {
            let score = try await client.learning.scoreLesson(conversationId: conversationId)
            phase = .done(score)

            // Refresh home ngầm
            Task.detached { [client] in
                async let _ = client.learning.dashboard()
                async let _ = client.learning.currentLesson()
            }
        } catch {
            phase = .error(error.localizedDescription)
        }
    }

    // MARK: - Lifecycle

    func cancel() {
        streamTask?.cancel()
        quizLoopTask?.cancel()
    }

    deinit {
        streamTask?.cancel()
        quizLoopTask?.cancel()
    }
}
```

---

## Checklist trước khi release SSE → Quiz → Score

- [ ] **SSE**: cancel stream khi view disappear (`onDisappear` hoặc `deinit`).
- [ ] **SSE**: render `streamChunk` realtime, không đợi `lesson_turn` mới hiện text.
- [ ] **SSE**: handle `.ttsError`/`.ttsTimeout` non-fatal (vẫn show text).
- [ ] **SSE**: phân biệt `.streamEnd(isFinished: false)` (còn turn) vs `true` (mở quiz).
- [ ] **SSE**: handle `reason == "timeout"` → đi quiz, hiện toast.
- [ ] **SSE**: chỉ tạo 1 conversation cho cả lesson, không tạo mới mỗi turn.
- [ ] **Quiz**: gọi `quizDetail` **trước** mỗi `quizEval` (start timer).
- [ ] **Quiz**: KHÔNG pre-fetch `quizDetail` cho cả list (timer chạy ngay).
- [ ] **Quiz**: build `UserAnswer` đúng type (`.index` cho MCQ, `.text` cho text).
- [ ] **Quiz**: handle `ERR105` (hết giờ) → sang quiz kế, không alert.
- [ ] **Quiz**: dừng loop khi `allQuizCompleted == true`.
- [ ] **Score**: chỉ gọi sau khi `allQuizCompleted == true`.
- [ ] **Score**: refresh `dashboard()` + `currentLesson()` sau khi nhận `LessonScore`.
- [ ] **Score**: cache `LessonScore` để offline view.
- [ ] **Lifecycle**: cancel tất cả Task ở `deinit` để tránh leak.

---

## Tham khảo

- [SDK_USAGE_LOGIN_TO_SCORE.md](SDK_USAGE_LOGIN_TO_SCORE.md) — flow tổng quát từ login
- [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) §5 — best practice + config
- [test-flow-login-to-score.md](test-flow-login-to-score.md) — bằng chứng test E2E trên dev server
- `Sources/AperoServiceKitSwift/Streaming/` — `LearningSSEParser`, `LearningStreamEvent`
- `Sources/AperoServiceKitSwift/Core/LearningService.swift` — signature đầy đủ
- `Sources/AperoServiceKitSwift/Models/Learning/` — `Session.swift`, `Quiz.swift`, `Score.swift`, `LessonDetail.swift`
