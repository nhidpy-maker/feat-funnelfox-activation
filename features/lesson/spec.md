# Feature: Lesson

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.lesson`
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat,
> nhưng mọi thay đổi đều qua PR bạn duyệt.
> _Được điều chỉnh lại từ ví dụ mẫu để khớp code thật (src: IIP505). Đây là
> **domain nội dung lesson** dùng chung phía sau Home, Scenario Detail, AI Speaking, Quiz, Summary._

## Mục đích
Một **Lesson** là một đơn vị nội dung học mà người dùng đi qua: một scenario kèm
mission, vocabulary, phrase, và một quiz cuối. Feature này sở hữu **domain dữ liệu lesson**
— fetch danh sách lesson (roadmap), lesson detail, trạng thái/unlock state, và lịch sử score
— mà các màn hình hướng tới người dùng render. Một lesson đi từ `AVAILABLE` → được chơi (talk + quiz)
→ được chấm → lesson kế tiếp trở nên khả dụng (unlock do **server điều khiển** qua `LessonStatus`).

## Trong phạm vi
- Fetch **danh sách lesson** phân trang cho learning path hiện tại (`fetchLessons`, page 1 / limit 50). (src: `Data/Repositories/LessonRepositoryImpl.swift`)
- Fetch **lesson detail** theo id, kèm một `source` (LP → không param; `.explore` → `source=explore` để bỏ qua khoá LP). (src: cùng file)
- Surface `LessonStatus` (`AVAILABLE`/`UPCOMING`/`LOCKED`/`COMPLETED`), `lastScore`, và `pendingScore` (đã xong nhưng chưa chấm) để màn hình điều hướng đúng.
- (Đã ghi tài liệu, chưa nối) các endpoint lesson stats / lịch sử score.

## Ngoài phạm vi (do nơi khác sở hữu)
- Render roadmap → `home`. Briefing → `scenario-detail`. Talk trực tiếp → `ai-speaking`. Quiz → `quizz-practice`. Scoring/summary → `lesson-summary`. Sinh learning path → `onboarding`.

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /learning/lessons`, `GET /learning/lessons/{id}`; (chỉ-tài-liệu: `/learning/lesson-stats`, `/learning/lessons/{id}/scores`, `/learning/current-lesson`).
- `contracts/db/schema.sql` → `Lesson`, `LessonDetail`, `LessonStatus`, `LessonScore`, `LessonMission`, `LessonScenario`, `LessonVocabulary`, `LessonPhrase`, `LessonQuestion`, `CEFRLevel`, `ConversationSource`.
- `contracts/design/tokens.json`.

## Tiêu chí nghiệm thu  (← ĐÂY là cổng CI)
- [ ] AC1: Danh sách lesson tải được và map đúng `status` + `lastScore` của từng item.
- [ ] AC2: Lesson detail tải được cho LP (không có param source) và Explore (`source=explore`, bỏ qua khoá).
- [ ] AC3: `pendingScore == true` được surface để caller điều hướng tới scoring thay vì chơi lại.
- [ ] AC4: Lesson `LOCKED`/`UPCOMING` không chơi được (xử lý 403 ERR107).
- [ ] AC5: Không có giá trị design hardcode trong diff.

## Logic engine — Lesson state machine (BA spec; ⚠️ HAI PHIÊN BẢN MÂU THUẪN)
> src: `AI-Speaking/logic-lesson-states-v5.md` và `logic-lesson-states-v6.md`. **Chưa chốt** chọn bản nào.
> Xem `decisions/0004-learning-engine-logic.md` §5.

Vòng đời runtime của một lesson (Talk → Quiz → Scoring → Summary) được mô tả ở 2 bản đối nghịch:

- **v5 — có resume/pending/expiry:** BE-authoritative timer; thoát ra (back/hide/kill/mất mạng) → `TALK_PENDING`/`QUIZ_PENDING`,
  BE **vẫn đếm ngược**; vào lại còn giờ → tiếp, hết giờ → auto `*_DONE`. Quiz window **1 giờ**. Bỏ EXPIRY-về-AVAILABLE
  (luôn tiến lên DONE). ~10 endpoint: `start/pause/resume/heartbeat/status/quiz-start/quiz-resume/complete/...`. v1.0.0 chạy
  hoàn toàn local (không BE, không heartbeat).
- **v6 — thoát = reset, làm lại hết:** 5 trạng thái (Chưa làm → Đang Talk → Chờ Quiz → Quiz dở → Xong hết). Thoát ở
  bất kỳ phase ②③④ (kể cả hide 1 giây) → **reset về ① Chưa làm**, KHÔNG save/resume/pending. Chỉ lưu data khi
  **COMPLETED**. 8 endpoint (bỏ pause/resume/heartbeat). "Đơn giản, không edge case."

Điểm chung 2 bản: 3 mốc chính (AVAILABLE→IN_PROGRESS khi AI nói opening + timer start; →COMPLETED khi Summary hiện);
Talk kết thúc khi **hết timer HOẶC 3/3 mission done**; COMPLETED = khóa vĩnh viễn, không replay; max 1 session
IN_PROGRESS/user. ⚠️ Endpoint cả hai bản dùng `/lesson/{id}/...` — **KHÁC** endpoint thật client gọi
(`/conversations` + `/learning/session/{conversationId}`); đây là contract đề xuất, chưa hiện thực.

→ **Cần PM quyết v5 hay v6** trước khi BE build (đây là quyết định thiết kế, không phải chi tiết).

## Câu hỏi còn mở
- Unlock do server điều khiển (không có bảng `unlocks` phía client — đây là app mobile, không có DB cục bộ). Xác nhận không cần thêm logic unlock phía client.
- Chênh lệch path `lesson-stats` vs `/progress` trong tài liệu — cái nào là chuẩn?
- Endpoint lịch sử score chưa được nối phía client — có cần cho v1?
- (BA) **Chốt v5 (resume) hay v6 (reset)** cho lesson state machine? Quiz window 1 giờ (v5) có còn không?
