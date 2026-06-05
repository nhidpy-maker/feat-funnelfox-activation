# Feature: Report

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.report`
> Kênh Discord: **#feat-report**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-report; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Phần thân bên dưới được dựng ngược từ `Presentation/Main/Report/*` (src: IIP505)._

## Mục đích
**Dashboard** của người học (tab thứ ba) — L-Score tổng, tóm tắt target/profile, phân tích
theo từng kỹ năng, và hai biểu đồ chuỗi thời gian (quality score + thời lượng học theo tuần).
Đồng thời là điểm vào Settings và Language.

## Trong phạm vi
- Nạp dashboard overview + người dùng hiện tại song song; tính `lScore`, `CardType` (starter/active/behind/offPace từ trạng thái dashboard), và sáu dim `SkillProgress` (D1–D6). (src: `ReportViewModel.swift`)
- `ProfileSummary`: avatar (mặc định = ảnh **Mascot**, không phải ảnh placeholder cũ — src: discord msg 1512374285354795049), tên hiển thị, vòng score; `TargetCardView` (target onboarding / CEFR / thời lượng). Sửa target mở `TargetModifyBottomSheet` → **re-target được gate sau** `paywallGate.show(.retargetReportClick)` (chỉ premium).
- Banner trạng thái `LearningCardView` → `paywallGate.show(.bannerReportClick)`.
- Hai biểu đồ độc lập, mỗi cái có state period riêng (Tuần này / Tháng này) và vòng đời riêng (`QualityChartHolder`, `WeeklyChartHolder`): dropdown period, skeleton loading, error + retry.
- Điểm vào Settings qua nút nav bên trái (push Setting trong stack Report).

## Ngoài phạm vi (thuộc nơi khác)
- Màn Settings & Language (push trong stack này) → `setting`, `language`.
- UI paywall → `monetization`. Tính score → phía server.

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → `GET /learning/dashboard?days&period` (gọi 3 lần — overview + mỗi chart), `GET /auth/me`; re-target hiện thực qua `POST /learning/onboarding` (re-onboarding), rồi re-fetch `/auth/me`.
- `contracts/db/schema.sql` → `Dashboard`, `DashboardLearningTime`, `DashboardOverallScore`, `DashboardPeriod`, `User`, `CardType`, `LearningStatus`.
- `contracts/design/tokens.json` → màu chart, brand ramp, `color.semantic`.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Dashboard nạp được L-Score tổng + 6 skill dim; skeleton + retry khi thất bại.
- [ ] AC2: Mỗi chart chuyển đổi period tuần/tháng độc lập với load/error state riêng.
- [ ] AC3: Sửa target mở paywall tại `retarget_report_click`; khi premium, nộp re-target và refresh profile.
- [ ] AC4: Banner trạng thái mở paywall tại `banner_report_click`.

## Logic engine — phân loại user 4 segment (BA spec; src: `Dashboard-Report/profile-report-phan-loai-user-v1.md`)
> Thuật toán quyết `LearningStatus`/`CardType` (Starter/Active/Behind/Off pace) mà server trả về để render CTA. Design intent.
- Chạy theo **thứ tự ưu tiên từ trên xuống**:
  1. **Starter** ⇔ `total_completed_lessons == 0`
  2. **Off pace** ⇔ `days_since_last_lesson ≥ 10`
  3. **Active** ⇔ `completed_lessons_this_week ≥ expected_lessons_by_today`
  4. **Behind** ⇔ còn lại (`< expected` và `days_since_last < 10`)
- `expected_lessons_by_today = floor(required_lessons_this_week × (current_day_of_week − 1) / 7)` (Mon=1…Sun=7) —
  đánh giá theo mốc trong tuần thay vì dồn toàn target từ đầu tuần. `required_lessons_this_week` do Learning Path Engine cấp.
- API đề xuất trả `{ user_segment, ...metrics, cta_key }`; mỗi segment map 1 CTA + tone (xem tài liệu §8).
- Liên hệ: badge **B09 Welcome Back** (Off pace + hoàn thành 1 bài) ăn theo phân loại này (`gamification`).

## Câu hỏi mở
- Chart fallback về dữ liệu **mock** `.preview` khi API trả về rỗng — khi rỗng có nên render một empty-state thật không?
- (BA) `current_day_of_week` + `expected_by_today` tính ở BE hay FE? Mốc Off-pace 10 ngày vs off-track retarget 7 ngày (LP) — hai ngưỡng khác nhau, cố ý?
- `targetCEFR` cố định là English ở v1; UI `deadlineWeeks` xử lý theo tháng ở nội bộ (`/4`, `*4`). Xác nhận đúng ý.
- Handler sửa avatar + tooltip score là stub rỗng — có thuộc phạm vi v1?
