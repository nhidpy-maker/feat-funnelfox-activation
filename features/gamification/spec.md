# Feature: Gamification

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.gamification`
> Discord channel: **#feat-gamification**
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat trong
> #feat-gamification; mọi thay đổi đều qua PR bạn duyệt.
> _Phần thân bên dưới được reverse-engineer từ các component Home/Onboarding (src: IIP505)._

## Mục đích
Động lực tiến độ nhẹ nhàng được đan vào các màn hình khác: một **mục tiêu lesson theo tuần**, một
**streak badge**, và các bong bóng **checkpoint** trên learning path. Code hiện tại **không** có
nền kinh tế XP/điểm/level nào.

## Trong phạm vi (những gì thực sự đang có)
- **Mục tiêu tuần** (thật, có server hậu thuẫn): `WeeklyTarget {goal, targetPerWeek, completedThisWeek}` lấy từ profile người dùng (`UserMapper.toWeeklyTarget` ← `GET /auth/me`). Render trên Home bởi `PersonalTargetCardView`: mục tiêu, "X/Y lessons" tuần này, tooltip thông tin, và một hàng cảnh báo khi `targetPerWeek > 30`. (src: `Domain/Entities/WeeklyTarget.swift`, `Home/Components/PersonalTargetCardView.swift`)
- **Checkpoint trên path** (thật, có server hậu thuẫn): `LearningPathCheckpoint {atLesson, type, message}` render thành các bong bóng `CheckPoint` (3 palette: pathProgress/quality/perDim) trên cả path onboarding lẫn path Home. (src: `Home/Components/CheckPoint.swift`)
- **Streak badge** (UI có, dữ liệu là **placeholder hardcode**): `HomeHeaderView.StreakBadgeView` (ngọn lửa + số đếm). `HomeViewModel.streak = 2` đang hardcode — không có tính toán/lưu streak. Các view badge này cũng chưa được đặt vào layout header thực tế.

## Ngoài phạm vi / chưa có
- Không có XP, điểm, coin, level, leaderboard, achievement, lưu daily-streak, hay hệ thống reward. Các pill CEFR "starting point"/"target level" chỉ mang tính thông tin, không phải reward.
- Dữ liệu mục tiêu tuần đến từ profile (thuộc nhu cầu dữ liệu của Home); paywall (pro badge) → `monetization`.

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /auth/me` (mục tiêu tuần); các response learning-path/lesson cung cấp checkpoint.
- `contracts/db/schema.sql` → `WeeklyTarget`, `LearningPathCheckpoint`, `LessonCheckpointType`, `Lesson.checkpoint`.
- `contracts/design/tokens.json` → `color.component.badge` (streak/pro), `color.component.learningPath` (palette checkpoint).

## Tiêu chí nghiệm thu  (← đây là cổng CI)
- [ ] AC1: Card mục tiêu tuần hiển thị `completedThisWeek/targetPerWeek` thật từ profile + cảnh báo >30.
- [ ] AC2: Bong bóng checkpoint render đúng vị trí `atLesson` với đúng palette.
- [ ] AC3 (gap): Streak phản ánh giá trị tính toán thật (hiện đang hardcode `2`).

## Logic engine — Badge V1 + Streak V2 (BA spec; src: `Gamification/*`)
> Logic BE đứng sau. ⚠️ Streak trên client hiện là placeholder hardcode (`HomeViewModel.streak = 2`); đây là spec
> để hiện thực thật. Design intent, chưa ship. Xem `decisions/0004-learning-engine-logic.md` §9.
- **Badge V1 — 12 badge, 4 nhóm** (`badge-v1-logic.md`): First Steps (B01 First Step / B02 Mission Complete / B03 Perfect Quiz),
  Speaking Quality (B04 Clear Voice D1≥80 / B05 Outstanding L≥85 / B06 Steady 3 bài liên tiếp ≥70),
  Habit (B07 streak 3 / B08 streak 7 / B09 Welcome Back từ Off-pace), Progress (B10 First 10 / B11 Mission Master 5× 3/3 / B12 Well-Rounded D1–D6≥70).
  - Trao **1 lần duy nhất**, kiểm **ngay** khi event trigger (không batch); nhiều badge cùng event → celebration tuần tự.
  - Event nguồn: `lesson_completed`, `talk_session_end`, `quiz_completed`, `scoring_result_received`, `streak_updated`.
  - Record: `badge_id`, `user_id`, `earned_at`, `trigger_lesson_id?`. (Lưu theo account, không theo device.)
- **Streak V2** (`streak-v2-logic.md` — V1 KHÔNG có streak): +1 khi hoàn thành ≥1 lesson full flow trong **ngày local**
  (L_score không cần ngưỡng); bỏ lỡ 1 ngày → reset **0** (không freeze/recovery/makeup); chỉ +1 1 lần/ngày.
  - "Ngày local" tính từ `timezone_offset` client gửi → BE convert `completed_at` (UTC) sang `activity_date` (local).
  - 4 điểm chạm: Home counter (🔥), **Streak Celebration Screen** (trước Lesson Summary, sau scoring), Report monthly calendar (`GET /learning/streak/calendar`), push reminder (~2h trước 00:00 local nếu chưa học).
  - Milestone animation: 7 / 30 / 100 ngày đặc biệt; B07/B08 ăn theo `current_streak == 3/7`.
- **Achievement/Wins (61)** — hệ "wins" lớn hơn (Quality/Per-Dim×CEFR/Path Progress/Halfway/Mastered) thuộc engine
  **`learning-path`** (`logic-update-lp-checkpoint-v2.md`); Streak wins (5/10/25/50 pass liên tiếp) cũng định nghĩa ở đó.

## Câu hỏi còn mở
- Một **streak** thật (daily/weekly) có nằm trong phạm vi không, hay badge chỉ mang tính trang trí lúc này? → BA spec Streak V2 trả lời "có, ở V2"; xác nhận đưa vào.
- (BA) Badge dùng bundle **IIP506** trong tài liệu vs **IIP505** trong code — cùng sản phẩm, xác nhận (xem `glossary.md`).
- Palette checkpoint đang suy ra theo index mảng, **bỏ qua** chuỗi `type` từ backend (vốn "hiện đang free-form") — có nên tôn trọng type của server không?
- Có nhu cầu cho một lớp gamification đầy đủ hơn (XP/level/achievement) không, hay giữ tối giản?
