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
- `ProfileSummary`: avatar, tên hiển thị, vòng score; `TargetCardView` (target onboarding / CEFR / thời lượng). Sửa target mở `TargetModifyBottomSheet` → **re-target được gate sau** `paywallGate.show(.retargetReportClick)` (chỉ premium).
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

## Câu hỏi mở
- Chart fallback về dữ liệu **mock** `.preview` khi API trả về rỗng — khi rỗng có nên render một empty-state thật không?
- `targetCEFR` cố định là English ở v1; UI `deadlineWeeks` xử lý theo tháng ở nội bộ (`/4`, `*4`). Xác nhận đúng ý.
- Handler sửa avatar + tooltip score là stub rỗng — có thuộc phạm vi v1?
