# Feature: Monetization

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.monetization`
> Kênh Discord: **#feat-monetization**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-monetization; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Phần thân bên dưới được dựng ngược từ `Presentation/Paywall/*` + `Data/Services/RevenueCat/*` (src: IIP505)._

## Mục đích
**Paywall thuê bao chạy trên RevenueCat**, hiển thị tại các placement có tên, cấp quyền
entitlement "pro" để unlock lesson và gate onboarding. Đây là bề mặt doanh thu của app.

## Trong phạm vi
- `RevenueCatManager` (singleton): cấu hình RC SDK lúc khởi động, đồng bộ Adjust id vào RC, preload toàn bộ offering theo placement, lấy `customerInfo`, expose `isPremium` đồng bộ (kiểm tra `entitlements["pro"].isActive`). Purchase theo placement/offeringId, restore, và map error→toast. (src: `RevenueCatManager.swift`)
- `PaywallGate` (`@Injected`): `show(placement) { isPremium, placement in … }` — short-circuit về thành công nếu đã premium, ngược lại set `presentedPlacement`. Được present **toàn cục** trong `AppCoordinatorView` dưới dạng `fullScreenCover`.
- `PaywallPresenter`: nạp RC offering (theo placement/offeringId), render `PaywallView` của RevenueCatUI; fallback sang `DefaultPaywallView` tuỳ biến khi không có offering; rỗng → tự dismiss; premium → dismiss.
- `RevenueCatPurchaseRepository` (actor): bọc các thao tác offerings/purchase/restore/kiểm tra entitlement của `Purchases.shared`.
- **Các placement đã wired** (7): `onboarding_paywall_201/202`, `settings`, `lesson_home_click` (node bị khoá ở Home), `lesson_explore_click` (bắt đầu Explore, unlock lesson), `banner_report_click` + `retarget_report_click` (Report).

## Ngoài phạm vi (thuộc nơi khác)
- Việc mỗi placement được trigger ở đâu nằm trong feature host (home/explore/report/onboarding/setting). Việc thực thi entitlement ở client (gate navigation/unlock) — nhưng nguồn xác thực subscription nay là **Backend** (check thẳng từ Apple Store), không còn chỉ dựa RevenueCat. (xem `decisions/0007-server-side-subscription-check.md`; source: discord msg 1512691332752211988)

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → chủ yếu là RevenueCat SDK (không phải API của ta). Phía backend: `POST /subscriptions/stripe/register`, `GET /subscriptions/current` (doc-only) cho luồng claim từ web-funnel.
- `contracts/db/schema.sql` → `PaywallPlacement` (7 placement key); entitlement id `"pro"`.
- `contracts/design/tokens.json` → `color.component.badge` (pro badge), brand ramp; phần lớn styling paywall do RevenueCatUI điều khiển.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: `paywallGate.show(placement)` short-circuit về thành công khi đã premium; ngược lại present offering của placement đó.
- [ ] AC2: Purchase/restore thành công sẽ lật `isPremium` và dismiss paywall, kích hoạt completion.
- [ ] AC3: Placement không có offering → fallback sang `DefaultPaywallView`.
- [ ] AC4: Cả 7 placement đều resolve được về một offering (hoặc về fallback).

## Logic engine — Paywall placement (BA spec; src: `Monetization/paywall-placement.md`)
> Logic *khi nào / ở đâu* hiện paywall + thiết kế P1. Design intent (tài liệu gốc là Confluence handout, có phần là task gỡ ảnh — chỉ phần mapping/psychology dưới đây là logic sản phẩm). Xem `decisions/0004-learning-engine-logic.md` §10.
- **Mapping placement P1–P7** (đối chiếu với 7 placement đã wired ở trên):
  - **P1 & P2** — onboarding tuần tự (`onboarding_paywall_201/202`); P1 đặt sau ONB trước Home, bật 1 lần ở D0; nút đóng (✕) của P2 theo cấu hình RevenueCat.
  - **P4** = `lesson_explore_click` (Explore) · **P5** = `lesson_home_click` (Home/Learn).
  - **Trigger lesson (P4 & P5)**: free **3 bài**; bài thứ **4** → vào Scenario Details → hết SD **mới** hiện paywall.
  - `banner_report_click` — 1 dòng riêng, điều hướng vào Speak → P5 (không ID).
  - **P7** = `home_discount_popup` — lần đầu vào Home → discount pop up (UI TBD).
- **P1 layout** long-scroll (psychology D0): Hero (cá nhân hóa) → Plan visual → Value-prop benefit-led → Social proof + testimonials → Pricing 2-tier + decoy + anchoring → Close(✕) delay 3–5s + CTA → Legal + Restore. (xem bảng 7 dòng tâm lý trong tài liệu)
- ⚠️ Tài liệu dùng bundle **IIP506**; cột ID P1–P7 "đề xuất, chưa chốt dứt khoát".

## Ràng buộc thuê bao ↔ email/device (BE)
- 1 email chỉ **kích hoạt sub một lần**; một device "ăn theo" email đã mua sub. Nếu email **chưa** mua sub thì vẫn đổi device được. (source: discord msg 1512744581832245248, 1512745590281342996, 1512747120518762596)

## Câu hỏi mở
- `RevenueCatManager.isPremium` có các dòng test-toggle bị comment ("duypd — uncomment to restore real entitlement check") — xác nhận bản ship dùng đúng check thật.
- (BA) Free-3-bài → bài-4 paywall sau Scenario Detail: gate này đã hiện thực chưa, hay placement chỉ trigger thủ công? P7 discount popup UI?
- Còn để lại nhiều `print("[Paywall] …")` + `Purchases.logLevel = .debug` — gỡ trước khi release?
- ~~Entitlement có nên được verify ở phía server, không chỉ phía client?~~ → **Đã chốt**: check qua Backend (nguồn Apple Store), xem `decisions/0007-server-side-subscription-check.md`. (source: discord msg 1512691332752211988, 1512692040239022160)
