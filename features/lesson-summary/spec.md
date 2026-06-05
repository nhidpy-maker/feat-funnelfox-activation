# Feature: Lesson Summary

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.lesson-summary`
> Discord channel: **#feat-lesson-summary**
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat trong
> #feat-lesson-summary; mọi thay đổi đều qua PR bạn duyệt.
> _Phần thân bên dưới được reverse-engineer từ `Presentation/Main/AISpeaking/Summary/*` (src: IIP505)._

## Mục đích
**Báo cáo điểm sau quiz**: điểm tổng, 6 thanh kỹ năng theo dimension, các từ/cụm đã sửa,
checklist mission, các lỗi hàng đầu, badge kỹ năng yếu nhất, và CTA sang lesson kế tiếp.
Đây là nơi điểm của lesson được chốt phía server.

## Trong phạm vi
- Gọi **scoring** khi xuất hiện, có retry (1 lần + 2 lần thử lại, backoff 2s/4s). Khi thất bại nó **vẫn ở màn Loading kèm màn hình "Thử lại đánh giá" (retry)** — không bao giờ hiện summary điểm-không (cổng QUIZ-06 qua `hasScore`). (src: `SummaryViewModel.swift`)
- **Trạng thái chờ chấm điểm**: bỏ màn loading cũ; trong lúc chờ scoring hiển thị model **3D mascot** ("mascot thinking") với các **trạng thái biểu cảm chọn random**. (chốt ở #feat-quizz-practice, source: discord msg 1512292225269370921)
- Map `SessionScore` → UI: điểm tổng; 6 dimension (Pronunciation/Fluency/Grammar/Vocabulary/Task/Register, ẩn nếu tất cả bằng không — "partial summary fallback"); bộ đếm vocab/phrase/mission + danh sách từng item (đúng nếu score ≥ 0.5); các lỗi hàng đầu; badge sub-dim/dim yếu nhất; thông tin lesson; lesson kế tiếp.
- CTA "Next lesson" vs "You've completed the path" (khi `nextLessonId == nil`) → hoặc bắt đầu lesson kế tiếp hoặc về home.
- **Chuyển sang lesson kế tiếp khi nhấn "Next lesson"** (chốt): call API fail lần 1 → mobile auto-retry **1 lần ngầm** (không hỏi user); thành công → vào luồng **Scenario Detail của lesson tiếp theo**; thất bại → hiện **Bottom Sheet** cho user chọn **Try Again** hoặc **Back to Home** ([Figma bottom sheet](https://www.figma.com/design/FSbG2FIBhHsCxSv7wmGnwh/iOS-English-App?node-id=2405-10643)). (source: discord msg 1512312456997769336, 1512318244478914680)
- Chỉ báo đang kết nối lại ("Đang kết nối..."); toast lỗi.

## Ngoài phạm vi (do nơi khác sở hữu)
- Tính score → phía server. Nối điều hướng → `HomeCoordinatorView` (Home). Quiz đứng trước nó → `quizz-practice`.

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `POST /learning/session/{conversationId}/score` (trả về full score 6-D + nextLesson).
- `contracts/db/schema.sql` → `SessionScore`, `SessionScoreMistake`, `SessionScoreLessonInfo`, `SessionScoreNextLesson`.
- `contracts/design/tokens.json` → `color.component.summary`, brand ramp.

## Tiêu chí nghiệm thu  (← đây là cổng CI)
- [ ] AC1: Scoring được thử kèm retry; khi thất bại dai dẳng người dùng thấy màn hình retry, **không bao giờ** thấy summary điểm-0.
- [ ] AC2: Score map ra 6 dimension, bộ đếm, danh sách item, lỗi hàng đầu, badge kỹ năng yếu nhất.
- [ ] AC3: Dimension toàn-không kích hoạt partial-summary fallback (ẩn dimension).
- [ ] AC4: Có lesson kế tiếp → CTA "Start next lesson"; không có → "completed the path" + về home.
- [ ] AC5: Nhấn "Next lesson", API fail lần 1 → auto-retry 1 lần ngầm; thành công → Scenario Detail lesson kế; thất bại → Bottom Sheet (Try Again / Back to Home). (source: discord msg 1512318244478914680)

## Logic engine — chấm điểm & overall (BA spec; src: `AI-Speaking/logic-cham-diem-lesson-overall.md`)
> Cách BE/LLM tính ra `SessionScore` mà màn này render. Design intent. Xem `decisions/0004-learning-engine-logic.md` §1.
- **1 LLM call** sau Talk + Quiz, input = full transcript + 5 quiz results + lesson metadata → output 6 dim (sub-dim),
  `vocab_scores`/`phrase_scores`/`mission_scores`, `weakest_dim`/`weakest_sub_dim`, `lesson_feedback`.
- **Công thức**: `V_score = Σvocab/5×100`, `P_score = Σphrase/3×100`, `M_score = Σmission/3×100`;
  `L_score = 0.25·V + 0.25·P + 0.50·M`. Mỗi item chấm **0/0.5/1.0**. Final gộp quiz: `V_final = (talk_vocab+quiz_vocab)/(5+quiz_vocab_count)×100` (tương tự P).
- **Text feedback per lesson** (NCKH-backed): khen trước → chỉ 1–2 lỗi chính có ví dụ sửa ("You said X → correct: Y") → 1 gợi ý actionable. Max 2 lỗi (cognitive load). Tiếng Anh + native language.
- **Overall mỗi 3 lesson**: buffer 3 lesson → trung bình → weighted update `overall.L_score`/dims theo `batch_count`;
  LLM sinh progress summary (strongest/focus/encouragement) + trend từng dim. UI checkpoint "X/Y lessons".
- ⚠️ 6 dim engine-internal thang **0.0–1.0**; nhưng `LessonScore` (card) là **Int**, `SessionScore` là **Float** (xem `glossary.md` "Score"). Khớp scale khi map.

## Câu hỏi còn mở
- Khi call API chấm điểm **thất bại sau khi retry hết** trong lúc đang ở màn "mascot thinking" → xử lý/hiển thị thế nào? (chưa chốt; source: discord msg 1512301029729763439)
- Khi click "Next lesson" mà call API lỗi → xử lý/hiển thị gì? Spec chưa đề cập. (chưa chốt; source: discord msg 1512305498630914079)
- Copy lẫn VN/EN ở các trạng thái loading/error — chuẩn hoá theo locale?
- Mock `SkillProgress.mockSkills` v.v. chỉ dùng DEBUG/Preview — xác nhận không rò sang release.
- (BA) Overall update mỗi 3 lesson + `last_overall_feedback` — endpoint `/learning/session/overall` hiện là doc-only; ai trigger batch (BE cron hay client)?
