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
- Việc mỗi placement được trigger ở đâu nằm trong feature host (home/explore/report/onboarding/setting). Việc thực thi entitlement **chỉ ở phía client** (gate navigation/unlock).

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → chủ yếu là RevenueCat SDK (không phải API của ta). Phía backend: `POST /subscriptions/stripe/register`, `GET /subscriptions/current` (doc-only) cho luồng claim từ web-funnel.
- `contracts/db/schema.sql` → `PaywallPlacement` (7 placement key); entitlement id `"pro"`.
- `contracts/design/tokens.json` → `color.component.badge` (pro badge), brand ramp; phần lớn styling paywall do RevenueCatUI điều khiển.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: `paywallGate.show(placement)` short-circuit về thành công khi đã premium; ngược lại present offering của placement đó.
- [ ] AC2: Purchase/restore thành công sẽ lật `isPremium` và dismiss paywall, kích hoạt completion.
- [ ] AC3: Placement không có offering → fallback sang `DefaultPaywallView`.
- [ ] AC4: Cả 7 placement đều resolve được về một offering (hoặc về fallback).

## Câu hỏi mở
- `RevenueCatManager.isPremium` có các dòng test-toggle bị comment ("duypd — uncomment to restore real entitlement check") — xác nhận bản ship dùng đúng check thật.
- Còn để lại nhiều `print("[Paywall] …")` + `Purchases.logLevel = .debug` — gỡ trước khi release?
- Entitlement có nên được verify ở phía server, không chỉ phía client?
