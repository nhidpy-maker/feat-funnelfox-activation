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

## Câu hỏi còn mở
- Một **streak** thật (daily/weekly) có nằm trong phạm vi không, hay badge chỉ mang tính trang trí lúc này?
- Palette checkpoint đang suy ra theo index mảng, **bỏ qua** chuỗi `type` từ backend (vốn "hiện đang free-form") — có nên tôn trọng type của server không?
- Có nhu cầu cho một lớp gamification đầy đủ hơn (XP/level/achievement) không, hay giữ tối giản?
