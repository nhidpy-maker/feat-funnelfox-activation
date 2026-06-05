# Feature: Quiz Practice

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.quizz-practice`
> Kênh Discord: **#feat-quizz-practice**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-quizz-practice; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Phần thân bên dưới được dựng ngược từ `Presentation/Main/AISpeaking/Quiz/*` (src: IIP505)._

## Mục đích
**Quiz sau hội thoại**: mascot đọc phần intro, rồi người dùng trả lời lần lượt từng câu
trong một chuỗi câu hỏi do LLM chọn (multiple-choice, read-aloud, sentence-build) dưới
một timer theo từng câu, có đánh giá local + server. Kết quả đổ vào score.

## Trong phạm vi
- Phase machine `idle → intro (mascot TTS) → loading → question → finished` (hoặc `failed`). Lấy danh sách quiz ID, rồi nạp chi tiết từng câu hỏi theo thứ tự. (src: `QuizViewModel.swift`)
- Ba loại câu hỏi:
  - **MCQ** — chấm local từ `payload.correctIndex`, hiện đúng/sai, vẫn ghi câu trả lời lên server (fire-and-forget).
  - **READ_ALOUD / SENTENCE_BUILD** — free text qua STT giữ mic, nộp để AI đánh giá; trạng thái câu trả lời `.submitted` hiện feedback trung tính (KHÔNG tiết lộ đúng/sai).
- **Đếm ngược** theo từng câu (`quizTime`); timeout tự nộp (MCQ → sai qua sentinel index -1; free-text → transcript hiện tại kể cả rỗng). Tự chuyển câu sau 3s; tự kết thúc sau câu cuối.
- Mascot đọc mỗi prompt qua TTS; có nút replay; barge-in dừng audio khi nhấn mic. Danh sách quiz rỗng → nhảy thẳng tới `finished`. `ERR111` được coi là `alreadyAnswered` (idempotent).
- **Chuyển từ quiz sang lesson summary**: call API fail lần 1 → update UI, mobile **tự động retry**; retry thành công → đi tiếp luồng vào lesson summary; retry thất bại → **tự động back về home**. Vào lại đúng lesson đó từ home → đi luồng check status `pending` như cũ. (source: discord msg 1512307463066488944)

## Ngoài phạm vi (thuộc nơi khác)
- Hội thoại trực tiếp → `ai-speaking`. Chấm điểm/tổng kết cuối → `lesson-summary` (điều hướng tới đó qua `onFinished`). Hạ tầng ghi âm STT → `Core/Speech`.

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /learning/session/{conversationId}/quizzes`, `GET …/quizzes/{quizId}` (khởi động timer), `POST …/quiz-eval`.
- `contracts/db/schema.sql` → `LessonQuestion`, `LessonQuestionType`, `LessonQuizPayload`, `QuizAnswer`, `QuizEvaluation`, `QuizEvaluationError`.
- `contracts/design/tokens.json` → `color.component.quiz` (progress, correct/incorrect, mic, nền tối).

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Danh sách quiz nạp được; câu hỏi hiển thị lần lượt theo thứ tự kèm progress bar.
- [ ] AC2: MCQ hiện đúng/sai ở local và vẫn ghi câu trả lời lên server.
- [ ] AC3: READ_ALOUD/SENTENCE_BUILD nộp text đã nói để AI eval và hiện feedback trung tính.
- [ ] AC4: Timeout theo từng câu tự nộp; tự chuyển sau 3s; kết thúc sau câu cuối.
- [ ] AC5: Danh sách quiz rỗng hoàn tất không lỗi; `ERR111` được xử lý như đã trả lời rồi.
- [ ] AC6: Khi chuyển sang lesson summary mà API fail lần 1 → auto-retry; thành công → vào lesson summary; thất bại → back về home; vào lại lesson từ home đi luồng check status `pending`. (source: discord msg 1512307463066488944)

## Logic engine — sinh & chấm quiz (BA spec; src: `AI-Speaking/logic-danh-gia-talk-quiz.md`)
> Logic BE quyết **5 câu hỏi nào** được sinh + cách chấm; client ở trên chỉ trình bày + nộp. Design intent.
- **Đúng 5 quiz/lesson**, phân bổ theo nhánh đánh giá Talk (vocab A/B/C/D × phrase PA/PB/PC/PD):
  LEARN → **MCQ** (item chưa dùng), DRILL → **READ_ALOUD** (item sai), CHALLENGE → **SENTENCE_BUILD** (transfer).
  Quy ước ~3 slot vocab + ~2 slot phrase; item ưu tiên theo Leitner (sai nhiều → score thấp → gặp gần đây).
- **Scoring per type** (0 / 0.5 / 1.0): MCQ đúng=1, sai-rồi-đúng=0.5; READ_ALOUD theo ASR confidence (≥0.7=1, 0.4–0.7=0.5, <0.4=0); SENTENCE_BUILD do LLM check (đủ từ+grammar=1, đủ từ+lỗi=0.5, thiếu từ=0).
- **Timing organic**: quiz kết thúc khi xong 5 câu, cap `quiz_max = talk_duration × 0.5` (A1/A2 150s, B1/B2 210s, C1/C2 300s); vượt cap → auto submit, câu chưa làm tính sai.
- Quiz **bổ sung** vào điểm Talk (V_final/P_final gộp talk+quiz) — user sai ở Talk nhưng đúng ở Quiz → điểm tăng (xem `lesson-summary`).

## Câu hỏi mở
- Audio câu hỏi **chỉ là TTS on-device**; code có ghi chú "switch to `.remote(url)` when SDK ships audio URL" — cần theo dõi việc này.
- Text intro đang hardcode — nên server- hay config-driven?
- (BA) Phân bổ 5 quiz theo nhánh A/B/C/D × PA/PB/PC/PD đã hiện thực phía BE chưa, hay client hiện chỉ nhận list quiz đã chọn sẵn?
