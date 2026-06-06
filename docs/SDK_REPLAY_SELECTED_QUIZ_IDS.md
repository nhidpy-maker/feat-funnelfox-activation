# Replay session — `selectedQuizIds` không còn bị mất

> **Fix 2026-06-06** · Liên quan: [§5.4 Session (SSE)](MOBILE_API_INTEGRATION_v2.md#54-session-sse-streaming) · API: `POST /api/v1/learning/session/:convId`, `GET /api/v1/learning/session/:convId/quizzes`

Tài liệu này hướng dẫn cách xử lý **replay** một conversation đã kết thúc khi dùng SDK, và mô tả bug `selectedQuizIds` bị rỗng đã được sửa.

---

## 1. Replay là gì

Khi một conversation đã **kết thúc** — do `timeTalk` hết giờ (`reason == "timeout"`) hoặc học xong bình thường (`reason == "completed"` / `nil`) — thì **mọi** lần gọi `streamSession` tiếp theo, **kể cả turn mở body rỗng**, chỉ **replay** lại đúng trạng thái kết thúc đó:

- Server **không** sinh turn assistant mới.
- Server **không** lưu message bạn gửi.
- SSE phát lại `lesson_turn` / `stream_end` với `flags.isFinished == true` và `reason` tương ứng.

Tình huống thường gặp:

- User back ra khỏi màn quiz rồi vào lại lesson.
- App bị kill ngay sau khi lesson finish, mở lại để chấm quiz.

## 2. Bug đã sửa

| | Trước | Sau (2026-06-06) |
|---|---|---|
| Replay sau khi finished | `selectedQuizIds: []` → màn quiz **trống** | Đọc lại danh sách quiz **đã lưu bền**, trả **đúng list như event kết thúc lần đầu** |
| Nguồn đối chiếu | — | Khớp 1:1 với `GET /session/:convId/quizzes` (`client.learning.quizList`) |
| Khi nào còn `[]` | (không phân biệt được) | **Chỉ** khi lesson thực sự không có quiz nào |

## 3. Dùng với SDK

Không cần phân biệt "đang học lần đầu" vs "replay" — cứ dựa vào `isFinished == true` rồi đọc `selectedQuizIds`:

```swift
// Mở / vào lại conversation; nếu đã finished thì đây là replay.
for try await event in client.learning.streamSession(conversationId: convId) {
    switch event {
    case .lessonTurn(let payload) where payload.flags.isFinished:
        // Replay hoặc finish lần đầu: selectedQuizIds luôn đúng, không còn rỗng.
        // payload.reason == "timeout" | "completed" | nil
        showQuizScreen(quizIds: payload.selectedQuizIds)

    case .streamEnd(_, _, let isFinished, let quizIds, let reason) where isFinished:
        // quizIds khớp với lần finish đầu tiên (reason dùng để phân biệt completed/timeout)
        showQuizScreen(quizIds: quizIds)

    default:
        break
    }
}
```

Nếu chỉ cần danh sách quiz mà **không** muốn mở stream lại, gọi thẳng endpoint quizzes — trả `[Question]`, mỗi `.id` khớp 1:1 với item trong `selectedQuizIds`:

```swift
let questions = try await client.learning.quizList(conversationId: convId)
// questions[].id == quiz ref == item trong selectedQuizIds
```

## 4. Lưu ý

- **Quiz**: luôn dựa vào `isFinished == true` rồi dùng `selectedQuizIds` — không cần biết là replay hay không.
- **Phân biệt completed vs timeout**: dùng `reason` (`"timeout"` = hết giờ `timeTalk`; `"completed"` / `nil` = học xong) — **không** suy ra từ `selectedQuizIds`.
- **`[]` rỗng**: chỉ hợp lệ khi lesson không có quiz. Nếu trước đó lesson có quiz mà replay trả `[]`, đó là dấu hiệu chạy trên server **chưa** có fix này.
