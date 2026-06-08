# SDK Changes — phiên bản 2026-06 (hướng dẫn tích hợp & migrate)

> Đồng bộ theo changelog `MOBILE_API_INTEGRATION_v2.md` (2026-06-06 → 2026-06-08). Tài liệu này chỉ liệt kê **những phần SDK đã đổi** và cách caller cập nhật. Các thay đổi backend khác (quiz ≤5, replay `selectedQuizIds`, funnelfox miễn signature) **không** đổi API SDK — xem ghi chú cuối.

## TL;DR

| # | Thay đổi | Loại | Caller phải làm gì |
|---|---|---|---|
| 1 | `flags.missionMomentTitle` trong SSE `lesson_turn` | **Thêm field** (non-breaking) | Đọc thêm field nếu cần hiển thị mission moment |
| 2 | Khối `apple` của `/subscriptions/current` → cùng shape `stripe` | ⚠️ **Breaking** | Đổi cách check active; bỏ `hasActiveSub`/`isFrozen`/`subscription` |
| 3 | `appleRegister(...)` deprecated | **Deprecation** | Gắn `appAccountToken = deviceId` lúc mua IAP; bỏ dần `appleRegister` |

---

## 1. SSE `lesson_turn` — thêm `flags.missionMomentTitle`

`LessonTurnFlags` có thêm field optional:

```swift
public struct LessonTurnFlags {
    public let isFinished: Bool
    public let missionMoment: Bool
    public let missionMomentTitle: String?   // ← MỚI: tiêu đề mission moment, nil khi missionMoment == false
    public let justCompleted: [String]       // mission IDs vừa hoàn thành ở turn này
}
```

Non-breaking: code cũ không đọc field này vẫn biên dịch & decode bình thường (decoder dùng `decodeIfPresent`).

```swift
case .lessonTurn(let payload):
    if payload.flags.missionMoment {
        showMissionMoment(title: payload.flags.missionMomentTitle)  // String khi missionMoment == true
    }
    markCompleted(payload.flags.justCompleted)   // ["mission.001"], rỗng [] nếu không có
```

> Lưu ý các field đã ở shape array từ trước (không đổi ở phiên bản này): `npcLines: [NpcLine]` (object có `emotion/action/pace/emphasis`), `displayMissions: [String]`. Nếu code của bạn từng coi chúng là `String`/`Bool` thì cần xem lại — nhưng model SDK đã đúng array.

---

## 2. ⚠️ Breaking — khối `apple` của `current()` đổi shape

Backend chuyển Apple sub sang **trust Midas 100%**: khối `apple` giờ **passthrough nguyên response Midas** — **cùng shape** với khối `stripe`.

### Trước (shape cũ — đã bỏ)

```swift
// KHÔNG còn nữa:
sub.apple?.hasActiveSub   // Bool?
sub.apple?.isFrozen       // Bool?
sub.apple?.subscription   // AppleSubscription?  (originalTransactionId, appleProductId, ...)
```

### Sau (cùng `ProviderSubscriptionBlock` với stripe)

```swift
public struct CurrentSubscription {
    public let apple: ProviderSubscriptionBlock?   // cùng type với stripe
    public let stripe: ProviderSubscriptionBlock?
    public var isActive: Bool { /* apple/stripe.currentSubscriptions không rỗng */ }
}

public struct ProviderSubscriptionBlock {
    public let customer: StripeCustomer?
    public let allSubscriptions: [SubscriptionItem]?
    public let byProvider: [SubscriptionProviderGroup]?
    public let currentSubscriptions: [SubscriptionItem]?   // ← FE đọc khối này
    public let hasMultipleActiveWarning: Bool?
}
```

> `StripeSubscriptionBlock` / `AppleSubscriptionBlock` vẫn còn dưới dạng **typealias** của `ProviderSubscriptionBlock` — code khai báo type không gãy. Chỉ code đọc `hasActiveSub`/`isFrozen`/`subscription` mới phải sửa.

### Cách migrate

```swift
// ❌ Trước
let active = (sub.apple?.hasActiveSub == true)
           || !(sub.stripe?.currentSubscriptions ?? []).isEmpty

// ✅ Sau — cả 2 khối check như nhau (hoặc dùng thẳng sub.isActive)
let active = !(sub.apple?.currentSubscriptions ?? []).isEmpty
           || !(sub.stripe?.currentSubscriptions ?? []).isEmpty

// hoặc đơn giản:
if sub.isActive { showPro() }
```

### Đọc 1 item (Apple vs Stripe dùng chung `SubscriptionItem`)

```swift
if let item = sub.apple?.currentSubscriptions?.first {
    item.provider          // "apple-store"
    item.productId         // "iip505.weekly.9.99" (Apple) | "prod_..." (Stripe)
    item.externalId        // originalTransactionId (Apple) | sub_... (Stripe)
    item.computedStatus    // ƯU TIÊN field này để check active
    item.isCurrentlyActive // true/false ngay lúc gọi API
    // item.status: có thể STALE nếu webhook miss — ĐỪNG dùng để check active.
    // Item Apple: stripe_priceId/currency = null, stripe_price/paid = 0.
}
```

> **Sub Apple hết hạn:** item vẫn nằm trong `allSubscriptions` với `computedStatus == "EXPIRED"`, `isCurrentlyActive == false`, nhưng `currentSubscriptions` **rỗng**. Cứ nhìn `currentSubscriptions`.

---

## 3. `appleRegister` deprecated — dùng `appAccountToken`

`POST /subscriptions/apple/register` **không còn cần** để `current()` thấy Apple sub. Điều kiện mới: mobile **phải gắn `appAccountToken = deviceId`** khi mua IAP.

```swift
// StoreKit 2 — gắn appAccountToken (UUID) khi purchase
let deviceUUID = UUID(uuidString: deviceId)!   // deviceId dùng cho login phải là UUID hợp lệ
let result = try await product.purchase(options: [.appAccountToken(deviceUUID)])

// Sau khi mua, sub hiện khi webhook Apple→Midas ngấm (vài giây):
var sub = try await client.subscriptions.current()
if sub.apple?.currentSubscriptions?.isEmpty != false {
    // chưa thấy → retry sau ít giây
}
```

`appleRegister(...)` vẫn còn (server vẫn chạy) nhưng được đánh `@available(*, deprecated)` — gọi sẽ có warning. Bỏ dần khỏi luồng mua/restore.

> ⚠️ `appAccountToken` của StoreKit là `UUID`. Đảm bảo `deviceId` app dùng (login, gắn sub theo thiết bị) là UUID hợp lệ để Midas định danh đúng.

---

## Không đổi API SDK (chỉ là hành vi backend)

Các thay đổi sau **không** cần sửa code caller — model/method giữ nguyên, chỉ hành vi server khác:

- **Quiz list ≤ 5 câu**: `client.learning.quizList(...)` luôn trả set của lần talk gần nhất (≤5), không trộn dồn khi học lại. Vẫn là `[Question]`.
- **Replay `selectedQuizIds`**: replay conversation đã finished trả đúng list — xem [SDK_REPLAY_SELECTED_QUIZ_IDS.md](SDK_REPLAY_SELECTED_QUIZ_IDS.md).
- **Talk timer — bot độc thoại không đốt giờ**: timer chỉ chạy từ message user đầu tiên; xem README §6 và [SDK_GUARD_EMPTY_QUIZ_NO_TALK.md](SDK_GUARD_EMPTY_QUIZ_NO_TALK.md).
- **FunnelFox onboarding miễn API Signature**: endpoint web no-auth, không thuộc client mobile — SDK không có method này.

---

## Verify

```bash
swift build
swift test --filter SubscriptionServiceTests   # 9 tests: apple active / stripe active / empty
swift test --filter DTOTests                    # decode missionMomentTitle
swift test --filter SSEParserTests
```

> 3 test `HTTPClientTests.testPutAbsolute*` fail là **pre-existing** (giới hạn `MockURLProtocol` capture body của streamed PUT trên macOS), không liên quan các thay đổi này.
