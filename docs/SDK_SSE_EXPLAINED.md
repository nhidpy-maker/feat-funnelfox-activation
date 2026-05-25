# Giải thích dễ hiểu: SSE → Quiz → Score

Tài liệu giải thích luồng "nói chuyện với bot qua SSE → làm quiz → chấm điểm" bằng **ngôn ngữ đời thường + ví dụ thực tế**.

> Bản chi tiết kỹ thuật: [SDK_SSE_TO_SCORE.md](SDK_SSE_TO_SCORE.md).

Hình dung như đi học tiếng Anh 1-1 với gia sư.

---

## 1. SSE là gì? — "Cuộc gọi điện thoại"

Bình thường gọi API kiểu **hỏi-đáp**: bạn hỏi 1 câu, server trả 1 câu, xong. Như nhắn tin.

**SSE là cuộc gọi điện thoại**: bạn bấm gọi 1 lần, rồi **giữ máy nghe liên tục**. Gia sư (bot) nói từng câu, từng từ, bạn nghe được ngay lập tức từng tí một, không phải đợi gia sư nói hết cả đoạn rồi mới gửi.

Trong SDK, "bấm gọi" = `client.learning.streamSession(...)`.

```swift
for try await event in stream {     // ← cái for này = "đang nghe điện thoại"
    // mỗi `event` = 1 câu/từ gia sư vừa nói
}
```

Khi gia sư nói xong → cuộc gọi tự cúp máy (loop kết thúc).

---

## 2. Mỗi lần "nói" với bot, bạn gửi cái gì?

Chỉ **2 thứ**:

```swift
SessionTurnRequest(message: "câu chữ", audioUrl: "file ghi âm")
```

| Tình huống | Gửi gì? | Như đời thực |
|---|---|---|
| **Mở đầu** lesson | Không gửi gì (`nil, nil`) | Vừa bấm gọi, đợi gia sư chào trước |
| Trả lời bằng **chữ** | Chỉ `message` | Nhắn chat |
| Trả lời bằng **giọng** | Cả `message` + `audioUrl` | Nói + gửi file thu âm |

Còn `conversationId`, token đăng nhập, headers... **SDK tự lo hết**. Bạn không cần nghĩ tới.

> Lưu ý: `audioUrl` bạn gửi đi là **mã file trên S3** (lấy từ `client.upload.uploadAudio(...)`). Không phải file thực, không phải link http.

---

## 3. Gia sư nói lại — 7 kiểu "câu" có thể nghe được

Mỗi `event` trong loop là 1 trong 7 loại. Hình dung như khi nghe điện thoại:

| Event | Đời thực | Bạn làm gì? |
|---|---|---|
| `streamChunk` | Gia sư **đang đánh máy từng chữ** | Append vào bubble chat (hiệu ứng typing) |
| `lessonTurn` | Gia sư **nói xong** + đính kèm metadata (gợi ý, tiến độ mission) | Update UI: hint, progress bar |
| `ttsReady` | Gia sư **gửi file thu âm** giọng nói | Phát audio |
| `ttsError`/`ttsTimeout` | Loa gia sư hỏng (text vẫn còn) | Bỏ qua, vẫn hiện text |
| `streamEnd` | Gia sư **nói "tôi xong rồi"** | Check `isFinished`: chưa xong → đợi bạn trả lời, xong → mở quiz |
| `error` | Đường truyền lỗi | Báo lỗi |

Thứ tự trong **1 lượt** gia sư trả lời:

```
chunk → chunk → chunk → lessonTurn → ttsReady → streamEnd
(text typing)            (text xong)  (có audio)  (kết thúc lượt)
```

---

## 4. Khi nào thôi nói chuyện, chuyển sang Quiz?

Khi `streamEnd` có `isFinished == true`:

```swift
case .streamEnd(_, _, isFinished: true, let quizIds, _):
    // → đóng màn chat, mở màn quiz
```

Đây là tín hiệu gia sư bảo: "OK đủ rồi, giờ làm bài kiểm tra nhé". Gia sư cũng đưa luôn **danh sách câu hỏi** (`quizIds`).

> Có 2 trường hợp `isFinished = true`:
> - Bạn nói chuyện đủ ý → gia sư cho qua
> - Hết giờ chat (server có giới hạn) → `reason: "timeout"`

---

## 5. Quiz hoạt động ra sao? — "Bài kiểm tra có bấm giờ"

### Bước 5.1: Lấy đề

```swift
let quizzes = try await client.learning.quizList(conversationId: ...)
```

Trả về danh sách câu hỏi, mỗi câu có **type**:
- **MCQ** = trắc nghiệm 4 đáp án
- **READ_ALOUD** = đọc to một câu cho trước
- **SENTENCE_BUILD** = ghép các từ thành câu

### Bước 5.2: ⚠️ QUY TẮC SỐNG CÒN

**Mỗi câu hỏi: phải gọi `quizDetail` TRƯỚC, rồi mới gọi `quizEval`.**

```swift
let detail = try await client.learning.quizDetail(...)   // ← BẮT BUỘC
// hiện UI cho user trả lời
let result = try await client.learning.quizEval(...)     // chấm điểm
```

**Tại sao?** Vì lúc gọi `quizDetail`, server **bấm đồng hồ** cho câu đó. Nếu bỏ qua `quizDetail` mà gọi thẳng `quizEval` → server trả lỗi "Quiz chưa start".

**Hệ quả quan trọng**: ĐỪNG load đề trước cả list. Làm từng câu một:

```
quizDetail(câu 1) → user trả lời → quizEval(câu 1)
quizDetail(câu 2) → user trả lời → quizEval(câu 2)
quizDetail(câu 3) → user trả lời → quizEval(câu 3)
...
```

Nếu bạn load `quizDetail` cho cả 5 câu cùng lúc → 5 đồng hồ chạy song song, user chưa kịp làm câu 2 đã hết giờ câu 5.

### Bước 5.3: Trả lời

Tùy type mà gửi đáp án khác nhau:

| Type | Gửi gì? |
|---|---|
| MCQ | `.index(2)` — số thứ tự đáp án (0, 1, 2, 3) |
| READ_ALOUD | `.text("I want a coffee")` — text bạn đọc được |
| SENTENCE_BUILD | `.text("I want a coffee")` — câu bạn ghép |

### Bước 5.4: Lặp đến hết

```swift
for quiz in quizzes {
    // detail → answer → eval
    if result.allQuizCompleted { break }   // ← server bảo "hết rồi"
}
```

---

## 6. Chấm điểm cuối cùng

Khi server bảo `allQuizCompleted == true`:

```swift
let score = try await client.learning.scoreLesson(conversationId: ...)
```

Bạn nhận về 1 báo cáo điểm khá chi tiết:

| Phần | Ý nghĩa |
|---|---|
| `scores.vScore / pScore / mScore / lScore` | 4 điểm chính (từ vựng / cụm / nhiệm vụ / ngôn ngữ tổng) |
| `dims.d1..d6` | 6 dimension: phát âm, fluency, ngữ pháp, từ vựng, hoàn thành task, tone |
| `weakestDim`, `weakestSubDim` | Bạn yếu nhất ở đâu (vd "D4a" = từ vựng cơ bản) |
| `summary` | 3-5 dòng nhận xét |
| `topTip` | 1 lời khuyên cải thiện |

Sau khi nhận điểm: bài này được đánh dấu **hoàn thành**, bài kế **mở khóa**. Nên gọi lại `dashboard()` + `currentLesson()` để màn home cập nhật.

---

## 7. Tóm tắt 1 phút

```
1. streamSession({})                        ← gọi điện cho gia sư, chưa nói gì
2. nghe event đến khi streamEnd             ← gia sư chào xong
3. streamSession({message: "tôi muốn..."})  ← bạn nói
4. nghe event đến khi streamEnd             ← gia sư đáp
5. Lặp bước 3-4 cho đến khi streamEnd.isFinished = true
6. quizList → [câu hỏi]
7. for mỗi câu:
      quizDetail (bấm giờ)
      → user chọn đáp án
      → quizEval (chấm)
      → nếu allQuizCompleted: dừng
8. scoreLesson → điểm
9. dashboard + currentLesson refresh
```

---

## 8. 3 lỗi dev hay mắc

| Lỗi | Hậu quả |
|---|---|
| Tạo conversation MỚI mỗi lần user nói | Bot mất context, lúc nào cũng chào lại từ đầu. Đúng: 1 conversation cho cả lesson. |
| Gọi `quizDetail` trước cả loạt | Đồng hồ chạy ngay, user mất giờ. Đúng: gọi từng câu một. |
| Không cancel stream khi user thoát màn | Task chạy nền vô tận, leak RAM + tốn pin. Đúng: `task.cancel()` ở `onDisappear`/`deinit`. |

---

## Đọc thêm

- [SDK_SSE_TO_SCORE.md](SDK_SSE_TO_SCORE.md) — bản chi tiết kỹ thuật (signature, edge case đầy đủ, full sample ViewModel)
- [SDK_USAGE_LOGIN_TO_SCORE.md](SDK_USAGE_LOGIN_TO_SCORE.md) — flow tổng quát từ login
- [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) — cài đặt + best practice kiến trúc app
