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
- Map `SessionScore` → UI: điểm tổng; 6 dimension (Pronunciation/Fluency/Grammar/Vocabulary/Task/Register, ẩn nếu tất cả bằng không — "partial summary fallback"); bộ đếm vocab/phrase/mission + danh sách từng item (đúng nếu score ≥ 0.5); các lỗi hàng đầu; badge sub-dim/dim yếu nhất; thông tin lesson; lesson kế tiếp.
- CTA "Next lesson" vs "You've completed the path" (khi `nextLessonId == nil`) → hoặc bắt đầu lesson kế tiếp hoặc về home.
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

## Câu hỏi còn mở
- Copy lẫn VN/EN ở các trạng thái loading/error — chuẩn hoá theo locale?
- Mock `SkillProgress.mockSkills` v.v. chỉ dùng DEBUG/Preview — xác nhận không rò sang release.
