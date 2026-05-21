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
