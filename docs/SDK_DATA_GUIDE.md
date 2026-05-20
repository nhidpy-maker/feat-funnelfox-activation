# AperoServiceKitSwift — Hướng dẫn sử dụng Data cho App

> Tài liệu này mô tả **từng trường dữ liệu** mà App cần đọc từ SDK theo từng màn hình / luồng nghiệp vụ.

---

## Mục lục

1. [Khởi tạo SDK](#1-khởi-tạo-sdk)
2. [Màn hình danh sách Lesson](#2-màn-hình-danh-sách-lesson)
3. [Màn hình chi tiết Lesson](#3-màn-hình-chi-tiết-lesson)
4. [Luồng Session (Chat SSE)](#4-luồng-session-chat-sse)
5. [Màn hình Quiz](#5-màn-hình-quiz)
6. [Màn hình Kết quả (Score)](#6-màn-hình-kết-quả-score)
7. [Màn hình Tiến độ (Progress)](#7-màn-hình-tiến-độ-progress)
8. [Onboarding](#8-onboarding)

---

## 1. Khởi tạo SDK

```swift
import AperoServiceKitSwift

let config = ApeConfig(
    appName: "MyApp",
    baseURL: URL(string: "https://api.example.com/")!,
    bundleId: "vn.apero.MyApp",
    tokenRefresher: { refreshToken in
        // Tự gọi refresh token và trả về (accessToken, refreshToken)
        return (accessToken: newAccess, refreshToken: newRefresh)
    }
)
let client = ApeClient(config: config)
```

**Lưu ý:** `tokenRefresher` là callback bắt buộc — SDK tự gọi khi access token hết hạn. App phải lưu `refreshToken` và trả về token mới.

---

## 2. Màn hình danh sách Lesson

**API:** `GET /learning/lessons`
**Gọi SDK:** `client.learning.listLessons()` → `[Lesson]`

### Struct `Lesson`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `id` | `String` | Key để gọi detail, tạo conversation |
| `status` | `LessonStatus` | Render trạng thái bài học (xem bảng bên dưới) |
| `scenario.title` | `String` | Tiêu đề bài học hiển thị trên card |
| `scenario.description` | `String?` | Mô tả ngắn (optional) |
| `scenario.backgroundImg` | `String?` | URL ảnh nền card |
| `context.name` | `String` | Nhãn context (vd: "Business", "Travel") |
| `topic.name` | `String` | Nhãn topic |
| `missions` | `[Mission]` | Danh sách mission — hiển thị số lượng (`missions.count`) |
| `lastScore?.overallScore` | `Int?` | Điểm lần chơi gần nhất (chỉ khi `status == .completed`) |
| `lastScore?.topTip` | `String?` | Gợi ý cải thiện từ lần chơi trước |
| `unlockedAt` | `String?` | ISO8601 string — thời điểm mở khóa |
| `completedAt` | `String?` | ISO8601 string — thời điểm hoàn thành |

### `LessonStatus`

| Giá trị | UI |
|---------|-----|
| `.available` | Card có thể bấm vào chơi |
| `.locked` | Card bị khoá, hiển thị icon lock |
| `.completed` | Card hiển thị điểm số + badge hoàn thành |

### Ví dụ

```swift
let lessons = try await client.learning.listLessons()

for lesson in lessons {
    print(lesson.scenario.title)         // "Job Interview"
    print(lesson.status)                 // .available / .locked / .completed
    print(lesson.missions.count)         // 3 (số mission)
    if let score = lesson.lastScore {
        print(score.overallScore)        // 85
    }
}
```

---

## 3. Màn hình chi tiết Lesson

**API:** `GET /learning/lessons/:id`
**Gọi SDK:** `client.learning.lessonDetail(id:)` → `LessonDetail`

### Struct `LessonDetail`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `id` | `String` | Truyền vào `createConversation(lessonId:)` |
| `lessonRef` | `String` | Mã tham chiếu nội bộ (ít dùng ở UI) |
| `intro` | `String?` | Đoạn giới thiệu bài học — hiển thị trước khi bắt đầu |
| `timeTalk` | `Int?` | Thời gian phase talk (giây) — dùng cho countdown timer |
| `timeQuiz` | `Int?` | Thời gian phase quiz (giây) — dùng cho countdown timer |
| `scenario.title` | `String` | Tiêu đề scenario |
| `scenario.backgroundImg` | `String?` | URL ảnh nền màn hình session |
| `level.code` | `String` | CEFR code (vd: "B1") |
| `level.label` | `String` | CEFR label đầy đủ (vd: "Intermediate") |
| `missions` | `[Mission]` | Danh sách mission hiển thị trong lesson (xem bảng bên dưới) |
| `vocabulary` | `[Vocabulary]` | Từ vựng cần học — hiển thị trước khi bắt đầu hoặc trong flashcard |
| `phrases` | `[Phrase]` | Cụm từ mẫu |
| `questions` | `[Question]` | Quiz items — lọc theo `selectedQuizIds` từ SSE để show đúng câu |

### Struct `Mission`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `id` | `String` | Identifier |
| `title` | `String` | Nội dung mission hiển thị (vd: "Greet the interviewer") |
| `intro` | `String?` | Hướng dẫn thêm |

### Struct `Vocabulary`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `id` | `String` | Identifier (dùng để map với `vocabScores` trong kết quả) |
| `vocabularyDisplay` | `String` | Từ hiển thị |
| `wordType` | `String?` | Loại từ (noun, verb, ...) |
| `definitionTarget` | `String?` | Định nghĩa bằng ngôn ngữ đích |
| `phonetic` | `String?` | Phiên âm IPA |
| `order` | `Int?` | Thứ tự sắp xếp |

### Struct `Phrase`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `id` | `String` | Identifier (dùng để map với `phraseScores`) |
| `text` | `String` | Nội dung cụm từ |
| `audioUrl` | `String?` | URL audio phát mẫu |
| `order` | `Int?` | Thứ tự sắp xếp |

### Struct `Question` (Quiz item)

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `id` | `String` | Key gửi lên `quizEval` + map với `selectedQuizIds` |
| `type` | `QuizType` | Loại quiz (xem bảng bên dưới) |
| `prompt` | `String` | Câu hỏi hiển thị |
| `quizTime` | `Int?` | Timeout riêng của câu này (giây) |
| `payload` | `QuizPayload` | Dữ liệu tuỳ theo type (xem bảng bên dưới) |

### `QuizType` và `QuizPayload`

| `type` | `payload` case | Trường cần dùng |
|--------|---------------|-----------------|
| `.mcq` | `.mcq(options:correctIndex:)` | `options: [String]` — render các lựa chọn; `correctIndex` dùng sau khi đã submit để show đáp án đúng |
| `.readAloud` | `.readAloud(promptDisplay:)` | `promptDisplay: String` — đoạn text user cần đọc to |
| `.sentenceBuild` | `.sentenceBuild(wordGiven:examples:)` | `wordGiven: [String]` — các từ user sắp xếp; `examples: [String]` — câu mẫu gợi ý |

### Ví dụ lấy quiz đúng sau SSE

```swift
// selectedQuizIds từ streamEnd event
let quizIds: [String] = ["q1", "q2"]
let detail: LessonDetail = ...

let quizzesToShow = detail.questions.filter { quizIds.contains($0.id) }
    .sorted { ($0.order ?? 0) < ($1.order ?? 0) }
```

---

## 4. Luồng Session (Chat SSE)

**API:** `POST /learning/session/:convId` (SSE)
**Gọi SDK:** `client.learning.streamSession(conversationId:turn:)`

### Bước 1 — Tạo conversation

```swift
let convId = try await client.learning.createConversation(lessonId: detail.id)
```

### Bước 2 — Stream session

```swift
// Turn đầu (greeting): không truyền gì
for try await event in client.learning.streamSession(conversationId: convId) {
    switch event {
    case .streamChunk(let content):
        // Append text đang stream vào chat bubble
    case .lessonTurn(let payload):
        // AI turn hoàn chỉnh — xử lý metadata
    case .ttsReady(let audioUrl):
        // Audio ready — prepend CDN base rồi phát
    case .ttsError, .ttsTimeout:
        // Fallback: chỉ hiển thị text, không phát audio
    case .streamEnd(_, _, let isFinished, let selectedQuizIds):
        // Kết thúc turn — nếu isFinished == true thì chuyển sang quiz
    case .error(let message):
        // Lỗi fatal — đóng session, hiển thị lỗi
    }
}

// Turn tiếp theo (user trả lời):
for try await event in client.learning.streamSession(
    conversationId: convId,
    turn: SessionTurnRequest(message: "Hello, I'm ready.", audioUrl: "uploads/xyz.mp3")
) { ... }
```

### `LearningStreamEvent` — chi tiết từng case

#### `.streamChunk(content: String)`
- **Dùng để:** Append `content` vào chat bubble đang stream (typing effect).
- Sau khi nhận `.lessonTurn`, xoá bubble streaming và thay bằng `botText` đầy đủ.

#### `.lessonTurn(LessonTurnPayload)`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `botText` | `String` | Text đầy đủ của AI — thay thế bubble streaming |
| `situation` | `String?` | Mô tả tình huống ngữ cảnh — hiển thị ở header/banner |
| `npcLines` | `[String]` | Các câu NPC nói — dùng cho game-style dialogue |
| `correction` | `String?` | Sửa lỗi ngữ pháp của user — hiển thị inline |
| `hint` | `String?` | Gợi ý câu trả lời — hiển thị khi user bấm "Hint" |
| `displayMissions` | `Bool` | `true` → show panel danh sách mission |
| `flags.isFinished` | `Bool` | `true` → lesson talk phase kết thúc |
| `flags.missionMoment` | `Bool` | `true` → highlight animation cho mission vừa đạt |
| `flags.justCompleted` | `Bool` | `true` → lesson mới hoàn thành lần này |
| `progress.completed` | `Int` | Số mission đã hoàn thành |
| `progress.total` | `Int` | Tổng số mission |
| `selectedQuizIds` | `[String]` | IDs quiz sẽ show (cũng có trong `streamEnd`) |
| `phase` | `String` | Phase hiện tại (hiện tại luôn là `"lesson"`) |

#### `.ttsReady(audioUrl: String)`
- `audioUrl` là **relative S3 key**, không phải URL đầy đủ.
- App phải **prepend CDN base URL** trước khi phát: `cdnBase + "/" + audioUrl`

#### `.ttsError(code:reason:retryable:)` / `.ttsTimeout(code:reason:retryable:)`
- Non-fatal. Bỏ qua audio, vẫn hiển thị text.
- `retryable: Bool` — có thể dùng để quyết định có hiển thị nút retry TTS không.

#### `.streamEnd(text:audioUrl:isFinished:selectedQuizIds:)`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `isFinished` | `Bool` | `true` → chuyển màn hình sang quiz |
| `selectedQuizIds` | `[String]` | Filter `LessonDetail.questions` lấy đúng câu quiz |
| `text` | `String?` | Full text (dùng nếu chưa có từ `lessonTurn`) |
| `audioUrl` | `String?` | Audio URL (relative key, cần prepend CDN) |

#### `.error(message: String)`
- Fatal. Đóng stream và hiển thị thông báo lỗi.

### `SessionTurnRequest` (gửi lên)

| Trường | Kiểu | Khi nào dùng |
|--------|------|-------------|
| `message` | `String?` | Câu trả lời text của user |
| `audioUrl` | `String?` | Key audio sau khi upload (từ `UploadService`) |

- Turn đầu (greeting): cả 2 đều `nil`.
- Chỉ text: `SessionTurnRequest(message: "Hello")`.
- Có audio: `SessionTurnRequest(message: transcript, audioUrl: s3Key)`.

---

## 5. Màn hình Quiz

**Gọi SDK:** `client.learning.quizEval(conversationId:request:)` → `QuizEvalResponse`

### Submit câu trả lời

```swift
// MCQ: truyền index (0-based)
let req = QuizEvalRequest(quizId: question.id, userAnswer: .index(2))

// READ_ALOUD / SENTENCE_BUILD: truyền text
let req = QuizEvalRequest(quizId: question.id, userAnswer: .text("The answer is..."))

let result = try await client.learning.quizEval(conversationId: convId, request: req)
```

### `QuizEvalResponse`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `quizId` | `String` | Xác nhận đúng câu |
| `quizType` | `QuizType` | Loại quiz |
| `score` | `Double` | Điểm 0.0–1.0 của câu này |
| `feedback` | `String?` | Nhận xét từ AI — hiển thị sau khi submit |

### Xử lý timeout

Nếu user không trả lời kịp:

```swift
let resp = try await client.learning.sessionTimeout(
    conversationId: convId,
    type: .quiz  // hoặc .lesson
)
// resp.selectedQuizIds — danh sách quiz IDs tiếp theo (nếu có)
```

---

## 6. Màn hình Kết quả (Score)

**Gọi SDK:** `client.learning.scoreLesson(conversationId:)` → `LessonScore`

> Gọi sau khi user hoàn thành toàn bộ quiz. Thao tác này finalize lesson và unlock lesson kế tiếp.

### `LessonScore`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `scores.lScore` | `Int` | **Điểm tổng (L_score)** — hiển thị lớn trên màn hình kết quả |
| `dims.d1.score` | `Double` | Điểm Pronunciation (0.0–100.0) |
| `dims.d1.label` | `String` | Nhãn dimension (vd: "Pronunciation") |
| `dims.d2.score` | `Double` | Điểm Fluency |
| `dims.d3.score` | `Double` | Điểm Grammar |
| `dims.d4.score` | `Double` | Điểm Vocabulary |
| `dims.d5.score` | `Double` | Điểm Task Completion |
| `dims.d6.score` | `Double` | Điểm Register |
| `vocabScores` | `[String: Double]` | Điểm từng từ vựng — key là `Vocabulary.id` |
| `phraseScores` | `[String: Double]` | Điểm từng phrase — key là `Phrase.id` |
| `missionScores` | `[String: Double]` | Điểm từng mission — key là `Mission.id` |
| `weakestSubDim` | `String?` | Dimension yếu nhất — dùng để gợi ý cải thiện |
| `summary` | `[String]` | Mảng nhận xét tổng hợp — hiển thị dạng bullet list |
| `topTip` | `String?` | Tip quan trọng nhất — highlight ở đầu màn hình kết quả |

### Hiển thị spider chart / radar chart

```swift
let dims = score.dims
let values: [Double] = [
    dims.d1.score,  // Pronunciation
    dims.d2.score,  // Fluency
    dims.d3.score,  // Grammar
    dims.d4.score,  // Vocabulary
    dims.d5.score,  // Task
    dims.d6.score   // Register
]
```

### Lịch sử điểm

**Gọi SDK:** `client.learning.lessonScoreHistory(lessonId:)` → `[LessonScoreHistoryItem]` (newest first)

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `overallScore` | `Int` | Điểm tổng lần chơi đó |
| `d1..d6` | `Int` | Điểm 6 dimensions |
| `wordCorrect/wordTotal` | `Int?` | Số từ đúng / tổng — tính % accuracy |
| `phraseCorrect/phraseTotal` | `Int?` | Số phrase đúng / tổng |
| `missionCompleted/missionTotal` | `Int?` | Số mission đạt |
| `summary` | `[String]` | Nhận xét |
| `topTip` | `String?` | Tip lần chơi đó |
| `createdAt` | `String` | ISO8601 — dùng để hiển thị "ngày chơi" |

---

## 7. Màn hình Tiến độ (Progress)

### `Progress` — `GET /learning/progress`

**Gọi SDK:** `client.learning.progress()` → `Progress`

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `totalLessons` | `Int` | Tổng số bài |
| `completedLessons` | `Int` | Số bài đã hoàn thành |
| `availableLessons` | `Int` | Số bài đang mở khóa |
| `lockedLessons` | `Int` | Số bài còn khóa |
| `progressPercent` | `Int` | % hoàn thành — dùng cho progress bar |
| `currentLevel?.code` | `String?` | CEFR level hiện tại (vd: "B1") |
| `currentLevel?.label` | `String?` | Label level (vd: "Intermediate") |

### `RollingScore` — `GET /learning/rolling-score`

**Gọi SDK:** `client.learning.rollingScore(startDate:endDate:)` → `RollingScore`

> Chỉ có dữ liệu khi `sessionCount >= 3`. Khi thiếu, tất cả score fields đều `nil`.

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `sessionCount` | `Int` | Số session trong khoảng — kiểm tra `>= 3` trước khi render |
| `overallScore` | `Int?` | Điểm trung bình tổng hợp |
| `d1..d6Score` | `Int?` | Điểm trung bình từng dimension |
| `d1..d6Focus` | `String?` | Gợi ý cải thiện cho từng dimension |
| `computedAt` | `String` | Thời điểm tính toán (ISO8601) |

### `OverallProfile` — `POST /learning/session/overall`

**Gọi SDK:** `client.learning.scoreOverall()` → `OverallProfile`
> Gọi mỗi 3 lessons hoàn thành để refresh profile tổng thể.

| Trường | Kiểu | Dùng để |
|--------|------|---------|
| `estimatedCEFR` | `String` | Level CEFR ước tính (vd: "B1") |
| `d1..d6` | `Double` | Score trung bình dài hạn từng dimension |
| `strengths` | `[String]` | Điểm mạnh — hiển thị dạng tag/chip |
| `weaknesses` | `[String]` | Điểm yếu — gợi ý cải thiện |

---

## 8. Onboarding

**Gọi SDK:** `client.learning.onboarding(_:)` — chỉ gọi lần đầu khi user mới tạo tài khoản.

### `OnboardingRequest`

| Trường | Kiểu | Bắt buộc | Dùng để |
|--------|------|:--------:|---------|
| `currentCEFR` | `CEFRLevel` | ✅ | Level hiện tại của user (A1–C2) |
| `userName` | `String?` | | Tên user để AI xưng hô |
| `age` | `Int?` | | Tuổi |
| `targetCEFR` | `CEFRLevel?` | | Level mục tiêu |
| `specificTarget` | `String?` | | Mục tiêu cụ thể ("IELTS 6.5") |
| `topics` | `[String]?` | | Chủ đề quan tâm |
| `deadlineWeeks` | `Int?` | | Số tuần muốn đạt mục tiêu |
| `studyDaysPerWeek` | `Int?` | | Số ngày/tuần học |
| `lessonsPerWeek` | `Int?` | | Số bài/tuần |
| `persona` | `String?` | | Phong cách AI teacher |
| `accent` | `String?` | | Giọng ("US", "UK", ...) |
| `feedbackStyle` | `String?` | | Phong cách phản hồi |
| `l1Language` | `String?` | | Ngôn ngữ mẹ đẻ |

---

## Tóm tắt luồng end-to-end

```
Login
  → Onboarding (lần đầu)
  → listLessons()           ← Màn hình danh sách
  → lessonDetail(id:)       ← Màn hình chi tiết
  → createConversation()    ← Tạo session
  → streamSession()         ← Chat SSE (talk phase)
      .streamChunk          → append bubble
      .lessonTurn           → render full turn + metadata
      .ttsReady             → phát audio (CDN base + audioUrl)
      .streamEnd(isFinished: true) → chuyển quiz
  → quizEval() × N          ← Màn hình quiz
  → scoreLesson()           ← Màn hình kết quả
  → (mỗi 3 bài) scoreOverall()
```
