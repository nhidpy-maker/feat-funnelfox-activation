# Mobile guide — User vào màn Talk nhưng không nói gì: tránh crash & điểm 0

> **Liên quan:** [§5.4 Session (SSE)](MOBILE_API_INTEGRATION_v2.md#54-session-sse-streaming) · [§5.4b Talk Timer Start/End](MOBILE_API_INTEGRATION_v2.md#54b-talk-timer-start--end-pauseresume) · cập nhật 2026-06-06
>
> SDK: `client.learning.talkStart / talkEnd / streamSession / quizList / scoreLesson`

Hướng dẫn này dành cho mobile, xử lý một bug **flow** (không phải bug API): khi user mở màn hình talk **nhưng không nói câu nào**, đến lúc đồng hồ phía app chạy hết giờ, app gọi lấy danh sách câu hỏi → **list rỗng** → app có thể **crash**, hoặc nếu vẫn cho qua bước chấm điểm thì **điểm = 0đ**, kéo tụt tổng điểm của user.

---

## 1. Triệu chứng

1. User vào màn Talk, ngồi im / không gửi message nào.
2. Đồng hồ đếm ngược **phía app** chạy hết → app coi như "hết giờ học".
3. App nhảy sang phase quiz và gọi `quizList(conversationId:)` → trả về **`[]`**.
4. Hậu quả:
   - Render quiz screen với mảng rỗng → **crash** (index out of range / unwrap nil).
   - Hoặc qua được màn quiz rỗng → gọi `scoreLesson` với 0 câu đúng → **điểm 0đ** → tụt điểm tổng (`scoreOverall` / rolling score).

## 2. Nguyên nhân gốc

**Timer phía server chỉ thật sự bắt đầu khi user gửi message đầu tiên** (§5.4). Đồng hồ đếm ngược trên app chỉ là UI — nó **không** phản ánh trạng thái server.

| | Đồng hồ phía app | Timer phía server (`talkStatus`) |
|---|---|---|
| Khi mở màn Talk | Bắt đầu đếm ngay | `notStarted` — chưa chạy |
| User chưa gửi message nào | Vẫn đếm tới 0 | Vẫn `notStarted`, `elapsedSec = 0` |
| Hết giờ phía app | App tưởng "đã học xong" | Server **chưa** finish, **chưa** sinh quiz |

Vì conversation chưa có lượt hội thoại nào nên **LLM chưa chọn quiz** → `selectedQuizIds = []`, và `quizList` trả `[]` một cách hợp lệ. Đây **không phải** lesson hết quiz — mà là **user chưa thật sự học**.

> So sánh: `[]` do "lesson không có quiz" (hiếm) vs `[]` do "user chưa talk nên chưa sinh quiz" (bug flow này) — phân biệt bằng `talkStatus`, không đoán qua riêng mảng quiz.

## 3. Hợp đồng đúng — server là nguồn sự thật

Đừng coi đồng hồ app hết giờ là tín hiệu "lesson đã xong". Trước khi vào quiz / chấm điểm, **luôn đối chiếu trạng thái server**:

- `talkStatus == .notStarted` (hoặc `elapsedSec == 0`) → **user chưa talk** → KHÔNG vào quiz, KHÔNG chấm điểm.
- Lesson chỉ thực sự kết thúc khi **SSE trả `isFinished: true`** (kèm `reason: "timeout"` nếu hết giờ thật, hoặc `"completed"`/`nil` nếu học xong).
- `selectedQuizIds` / `quizList` rỗng → **không** điều hướng sang quiz screen và **không** gọi `scoreLesson`.

## 4. Triển khai

### 4.1. Luôn pause timer khi rời màn Talk

Để server đếm giờ khớp thực tế (xem §5.4b), gọi `talkEnd` mỗi khi user rời màn hình (background, chuyển screen). Không gọi thì thời gian treo app vẫn bị tính.

```swift
func onLeaveTalkScreen() async {
    _ = try? await client.learning.talkEnd(conversationId: convId)   // pause, an toàn idempotent
}
```

### 4.2. Khi đồng hồ app sắp hết — đối chiếu server trước khi kết luận

```swift
func onLocalTimerElapsed() async {
    // talkEnd vừa pause vừa trả trạng thái mới nhất (status/elapsedSec/remainingSec)
    let state = try await client.learning.talkEnd(conversationId: convId)

    switch state.status {
    case .notStarted:
        // User chưa nói gì → KHÔNG có quiz, KHÔNG chấm điểm.
        // Giữ user ở màn Talk (nhắc user nói để bắt đầu), hoặc thoát mà không tính lesson.
        promptUserToStartTalking()

    case .running, .pending:
        // Vẫn còn giờ (elapsedSec < timeTalkSec) — app và server lệch nhịp.
        // Đồng bộ lại đồng hồ theo remainingSec, cho user học tiếp.
        syncCountdown(remainingSec: state.remainingSec)

    case .expired:
        // Hết giờ thật. Việc chuyển sang quiz do SSE quyết định (isFinished + reason "timeout").
        await proceedViaSSE()

    case .finished:
        // Học xong trọn vẹn — đi tiếp quiz/score theo flow chuẩn.
        await proceedViaSSE()
    }
}
```

> `talkStart`/`talkEnd` **idempotent theo trạng thái**, gọi sai lúc chỉ no-op và trả trạng thái hiện tại — an toàn để gọi đối chiếu (xem bảng trạng thái §5.4b). `talkStart` khi `notStarted` là **no-op**, không "ép" timer chạy.

### 4.3. Guard danh sách quiz rỗng (bắt buộc, ở MỌI nơi)

Dù đi qua SSE hay gọi trực tiếp, luôn chặn mảng rỗng trước khi render/chấm:

```swift
// Từ SSE
case .streamEnd(_, _, let isFinished, let quizIds, let reason) where isFinished:
    guard !quizIds.isEmpty else {
        // Không có quiz cho conversation này → KHÔNG mở quiz screen, KHÔNG scoreLesson.
        handleLessonWithoutQuiz(reason: reason)
        return
    }
    showQuizScreen(quizIds: quizIds)

// Hoặc khi lấy trực tiếp
let questions = try await client.learning.quizList(conversationId: convId)
guard !questions.isEmpty else {
    handleLessonWithoutQuiz(reason: nil)   // tuyệt đối KHÔNG gọi scoreLesson ở đây
    return
}
```

### 4.4. Không bao giờ chấm điểm khi chưa học

`scoreLesson` chỉ gọi khi đã **thực sự** có quiz và user đã trả lời. Không gọi `scoreLesson` chỉ vì đồng hồ app hết giờ — nếu không sẽ ghi nhận 0đ vào tổng điểm.

## 5. Checklist cho mobile

- [ ] Gọi `talkEnd` mỗi khi user rời màn Talk (background / đổi màn hình).
- [ ] Khi đồng hồ app hết giờ: gọi `talkEnd` và **đọc `status`** thay vì tự kết luận đã xong.
- [ ] `notStarted` / `elapsedSec == 0` → **không** vào quiz, **không** chấm điểm; nhắc user bắt đầu nói.
- [ ] `running` / `pending` → đồng bộ đồng hồ theo `remainingSec`, cho học tiếp.
- [ ] Chỉ vào phase quiz khi **SSE `isFinished: true`** (hoặc `talkStatus == .expired/.finished`).
- [ ] Guard `selectedQuizIds` / `quizList` **rỗng** ở mọi nhánh — không render quiz, không `scoreLesson`.
- [ ] Phân biệt completed vs timeout bằng `reason` trong SSE, không dựa vào riêng mảng quiz.
