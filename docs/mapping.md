# Learning Module API Flow

---

# 1. Onboarding

## API 5.1 — Submit Onboarding

```http
POST /learning/onboarding
Authorization: Bearer <accessToken>
```

### Description
- Submit onboarding data
- Sau khi submit thành công:
  - Backend sẽ generate `learningPath`
  - FE chuyển sang màn learning path

---

# 2. Home Screen

## API 5.2 — Get Lesson List

```http
GET /learning/lessons?page=1&limit=10
Authorization: Bearer <accessToken>
```

### Description
- Lấy danh sách lessons cho home screen

### Note
- Nếu `target` chưa tồn tại:
  - Hiện tại flow này đang pending / chưa xử lý

---

# 3. Current Learning Progress

## API 5.11 — Get Current Lesson

```http
GET /learning/current-lesson
Authorization: Bearer <accessToken>
```

### Description
- Dùng để check:
  - Lesson hiện tại
  - Tiến độ học
  - Resume learning flow

---

# 4. Old Lesson Score

## API 5.13 — Get Lesson Scores

```http
GET /learning/lessons/:lessonId/scores
Authorization: Bearer <accessToken>
```

### Description
- Xem điểm của lesson đã học xong

---

# 5. Scenario Detail Screen

## API 5.3 — Get Lesson Detail

```http
GET /learning/lessons/:lessonId
Authorization: Bearer <accessToken>
```

### Description
- Lấy detail của scenario / lesson

---

# 6. Speaking Flow

## Step 6.1 — Create Conversation

### API 5.4

```http
POST /conversations
Authorization: Bearer <accessToken>
Content-Type: application/json
```

### Response
- Trả về:
  - `conversationId`

---

## Step 6.2 — Start Learning Session (SSE)

### API 5.4

```http
POST /learning/session/:conversationId
Authorization: Bearer <accessToken>
Content-Type: application/json
Accept: text/event-stream
```

### Description
- Start speaking session
- API dạng SSE stream
- Receive realtime events từ AI

---

# 7. Quiz Flow

## Step 7.1 — Get Quiz Detail

### API 5.6

```http
GET /learning/session/:conversationId/quizzes/:quizId
Authorization: Bearer <accessToken>
```

### Description
- Get từng quiz theo `quizId`

---

## Step 7.2 — Quiz Evaluation

### API 5.7

```http
POST /learning/session/:conversationId/quiz-eval
Authorization: Bearer <accessToken>
```

### Description
- Submit answer
- Chấm điểm quiz hiện tại

---

# 8. Profile Screen

## API 5.12 — Dashboard Statistics

```http
GET /learning/dashboard?days={{days}}&period={{period}}
Authorization: Bearer <accessToken>
```

### Description
- Lấy dữ liệu dashboard:
  - Learning streak
  - Study time
  - Progress
  - Statistics

---

# 9. Summary / Final Score

## API 5.8 — Submit Lesson Score

```http
POST /learning/lessons/:lessonId/scores
Authorization: Bearer <accessToken>
```

### Description
- Call sau khi hoàn thành toàn bộ quiz
- Backend sẽ:
  - Chấm điểm final
  - Generate summary response
  - Return overall result



# Tóm tắt Ghi chú Công việc - Ngày 21/05

## 1. Màn Home (Màn hình chính)
- **API:**
  - Gọi API **5.3** để lấy danh sách bài học (List lessons). *Lưu ý: Anh Nghiêm chưa trả nên phần này đang nợ.*
  - Gọi API **5.13** cho phần Ngôi sao.
- **UI/UX:**
  - Thiếu thiết kế (design) cho màn hình Home khi người dùng truy cập lần đầu tiên.
- **Tiến độ:** Đang nợ phần kiểm tra (check) tiến độ học tập.

---

## 2. Scenario Detail (Chi tiết kịch bản)
- **API:** Gọi API **5.3** để lấy chi tiết bài học (Lesson detail).
- **UI/UX:** Cần hiển thị trạng thái chờ (loading) trong lúc tải dữ liệu nội dung bài học.
- **Dữ liệu:**
  - Phần Mission (Nhiệm vụ): Đã hoàn thành (Done).
  - Phần Vocab (Từ vựng) & Phrase (Cụm từ): Đang thiếu phần giải nghĩa (meaning).

---

## 3. AI Speaking (Tính năng nói với AI)
- **Luồng API:**
  - Gọi API **5.4** để tạo hội thoại (Create conversation).
  - Tiếp tục gọi API `/lesson/session/conversation`.
  - **Lỗi/Thiếu:** Khi vừa tạo cuộc hội thoại, cần gọi API lấy danh sách tin nhắn (List message) nhưng Backend (BE) đang thiếu API này.
- **Nhiệm vụ (Mission):**
  - Trả về từ AI dưới dạng SSE (Server-Sent Events) qua trường `flags: missionMoment`.
  - **Hiện tại:** UI chưa hiển thị cụ thể nhiệm vụ nào thành công mà chỉ hiển thị thông báo chung là "completed".
- **Highlight:** Chưa xác định rõ bên nào (Frontend hay Backend) sẽ trả về dữ liệu highlight Vocab/Phrase khi Mascot nói. *Gợi ý: Dữ liệu có thể nằm trong `lesson_turn`.*
- **Hoàn thành:** Sau khi kết thúc việc nói (Speaking), AI sẽ trả về trường `isFinished`.

---

## 4. Quiz (Trắc nghiệm)
- **API:** Gọi API **5.6** để lấy chi tiết Quiz.
- **Luồng chấm điểm:**
  - Chấm điểm ngay sau mỗi câu trả lời: Mobile gửi câu trả lời dạng `string` lên BE để tiến hành chấm điểm.
  - Khi hoàn thành tất cả câu hỏi, BE trả về trường `allQuizCompleted` -> thực hiện gọi API chấm điểm tổng.
- **Thời gian:** Nếu hết thời gian trả lời câu hỏi, hệ thống sẽ trả về mã lỗi `105`.
- **Loại Quiz:** BE cần nhận diện và xử lý thêm 3 loại quiz khác. Hiện tại mới chỉ hỗ trợ loại MCQ (Trắc nghiệm chọn đáp án).

---

## 5. Lesson Summary (Tổng kết bài học)
- **API:** Gọi API **5.8** để thực hiện chấm điểm và hiển thị kết quả tại màn hình này.
- **UI/UX:**
  - Đang thiếu phần tổng hợp chung.
  - Không cần định dạng in đậm (bold) đối với cụm từ (phrase).
  - Lược bỏ các phần hiển thị: `scenario: not used` và `quiz: ...` trên giao diện.

---

## 6. Profile (Trang cá nhân)
- **API:** Gọi API **5.8** chung.
- **Dashboard (Bảng điều khiển):** Gọi API **5.12** (`get/learning/dashboard`) để hiển thị:
  - Quality score (Điểm chất lượng): Hiển thị theo ngày (day).
  - Learning time (Thời gian học): Hiển thị theo chu kỳ/giai đoạn (period).
  - Hiển thị 4 Banner tương ứng với các giá trị trạng thái (`status value`).
