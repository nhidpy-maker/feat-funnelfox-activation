# Feature: Onboarding

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.onboarding`
> Kênh Discord: **#feat-onboarding**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-onboarding; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Phần thân bên dưới được dựng ngược từ module `Onboarding/` (src: IIP505)._

## Mục đích
Một onboarding **config-driven, chia bucket A/B**: một chuỗi màn hình story/question/paywall
cấu hình được từ xa ("Block A"), rồi tới một block finalize ("Block B") nộp profile của
người dùng và render **learning path** do AI sinh. Chạy một lần trước app chính (App stage `onboarding`).

## Trong phạm vi
- **Bootstrap**: nạp remote config (`RemoteConfigStore`, có fallback JSON đóng kèm) + finalize config song song. `FlowBucketer` gán flow theo cách tất định bằng `SHA256(anonId+flowIds) % 100` có trọng số giữa các flow, sticky trong UserDefaults, kèm `fallbackFlowId`. (src: `OnboardingRoot.swift`, `FlowBucketer.swift`)
- **Engine (Block A)**: duyệt các màn hình được bật (story / question / paywall). Màn paywall bị bỏ qua nếu đã premium. Hỗ trợ resume (lưu screenId; khôi phục nếu flow khớp). Analytics theo từng màn (view/exit/background/kill qua `HardDropTracker`, `OnboardingAnalytics`). Có arg DEBUG `-OBStartScreen`.
- **Question renderer**: text, single-select dạng list (tìm kiếm được), single-select dạng card, grid tile (gồm cả multi-select với `max_selections`, ví dụ chọn 3 chủ đề). Câu trả lời lưu trong `OnboardingUserProfile`.
- **Finalize (Block B)**: summary → submit (loading, tối thiểu 8s) → màn learning-path. Bước submit race giữa response / mất mạng / timeout; retry khi thất bại. Map các profile field key → `OnboardingSubmission` (age-range → trung điểm, goal-timeline → deadlineWeeks với sentinel "help"=999, ai-attitude → persona, v.v.). (src: `OnboardingUserProfile+Submission.swift`, `Finalize/*`)

## Ngoài phạm vi (thuộc nơi khác)
- Hiển thị paywall → `monetization` (qua `PaywallGate`). Sinh learning-path → server. Roadmap home sau onboarding → `home`.

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → `POST /learning/onboarding` (auth) — và `POST /learning/onboarding/funnelfox` không auth cho biến thể web-funnel. Remote config điều khiển chuỗi màn hình.
- `contracts/db/schema.sql` → `OnboardingSubmission`, `LearningPath` (+ `LearningPathLesson`/`Checkpoint`/`LessonDetail`), `CEFRLevel`, `UserOnboardingData`.
- `contracts/design/tokens.json`.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Việc chia bucket flow là tất định + sticky với một anonId cho trước; fallback về `fallbackFlowId` khi config lỗi.
- [ ] AC2: Mỗi loại câu hỏi render được + ghi nhận câu trả lời; multi-select tôn trọng `max_selections`.
- [ ] AC3: Màn paywall bị bỏ qua khi người dùng đã premium.
- [ ] AC4: Bước submit hiển thị loading ≥8s, xử lý response/timeout/disconnect, và hỗ trợ retry.
- [ ] AC5: Khi thành công, màn learning-path render và onboarding được đánh dấu hoàn tất.

## Câu hỏi mở
- `studyDaysPerWeek` / `lessonsPerWeek` / `accent` luôn được gửi nil — có chủ đích cho v1?
- Một config JSON default-paywall hardcode (TODO) nằm trong engine — thay bằng remote config?
- Đồng bộ FunnelFox/Stripe (`/subscriptions/stripe/register`) chỉ là doc-only / phía web — có cần luồng claim phía app không?
