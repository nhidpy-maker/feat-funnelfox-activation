# FunnelFox Activation Flow — Design Spec

**Date:** 2026-06-08
**Author:** PM + Claude Code
**Status:** Draft — pending BE contract PR

---

## Mục tiêu

Sau khi user mua subscription trên FunnelFox (web), họ click deep link để vào thẳng màn kích hoạt trong app Languoso. App xác minh email, unlock entitlement pro, rồi route đúng theo trạng thái onboarding của user.

---

## Scope

**Trong scope:**
- Deep link detect + parse email
- Màn ActivationView (nhập tay + pre-fill từ link)
- API call activate + xử lý error
- Post-activation routing (chưa OB → tiếp tục OB; đã OB → Home)
- Deferred deeplink (app chưa cài khi mua)
- Migration path sang token (thiết kế sẵn, chưa implement)

**Ngoài scope:**
- UI/logic FunnelFox web
- Tạo learning path (do BE tự xử lý)
- Apple Store Server webhook (thuộc decision 0007, separate PR)

---

## Deep Link Format

```
# Universal Link (production)
https://app.languoso.ai/activate?email=user%40example.com

# Custom scheme (fallback / dev)
languoso://activate?email=user%40example.com
```

**Migration sang token (BE sẵn sàng thì thêm param, không đổi path):**
```
https://app.languoso.ai/activate?token=<activation_token>
```

Quy tắc parse trong app:
- Path chứa `/activate` hoặc host là `activate` → intent kích hoạt
- `?email=` → pre-fill + tự kích hoạt sau khi user tap
- Không có email → hiện form nhập tay
- Tracking params (`utm_*`, `adj_t`) vẫn được merge bình thường song song

---

## API Contract

```
POST /auth/funnelfox/activate
Content-Type: application/json

Request:
{
  "email": "user@example.com"
}

Response (success 200):
{
  "data": {
    "accessToken": "...",
    "refreshToken": "..."
  }
}

Response (error):
{
  "error": {
    "code": "EMAIL_NOT_FOUND" | "ALREADY_ACTIVATED" | "EXPIRED_TOKEN",
    "message": "..."
  }
}
```

> ⚠️ Cần PR vào `contracts/api/openapi.yaml` — PM mở trước khi dev implement.

---

## Architecture

### Các file mới

```
IIP505/
  Presentation/Activation/
    ActivationView.swift
    ActivationViewModel.swift
  Domain/
    UseCases/ActivateFunnelFoxUseCase.swift
    Repositories/ActivationRepository.swift       (protocol)
  Data/
    Repositories/ActivationRepositoryImpl.swift
    Mappers/ActivationMapper.swift
  Tracking/
    DeeplinkHandler.swift                          (sửa — thêm AppIntent)
  Presentation/Main/Navigation/
    AppCoordinator.swift                           (sửa — thêm activationModal)
    AppCoordinatorView.swift                       (sửa — mount fullScreenCover)
  App/DI/
    ViewModelModule.swift                          (sửa — đăng ký activationViewModel)
    RepositoryModule.swift                         (sửa — đăng ký ActivationRepositoryImpl)
    UseCaseModule.swift                            (sửa — đăng ký ActivateFunnelFoxUseCase)
```

---

### DeeplinkHandler — AppIntent

Thêm `AppIntent` enum và `pendingIntent` publisher. Tracking params vẫn merge độc lập.

```swift
enum AppIntent {
    case funnelfoxActivation(email: String?)  // nil = hiện form nhập tay
}

// Trong DeeplinkHandler:
@Published private(set) var pendingIntent: AppIntent? = nil

// Trong handleOpenURL: detect path /activate
// Trong ingestDeferred: lưu vào UserDefaults nếu app chưa ready
```

**Deferred deeplink (app chưa cài):** Adjust gọi `ingestDeferred` trước khi `AppCoordinator.start()` xong. Giải pháp: lưu `pendingIntent` vào `UserDefaults` → `AppCoordinator.start()` đọc và present activation sau `silentLogin`.

---

### AppCoordinator — activationModal

```swift
// Thêm vào AppCoordinator:
struct ActivationContext: Identifiable {
    let id = UUID()
    let prefillEmail: String?
}

private(set) var activationModal: ActivationContext? = nil

func presentActivation(email: String?) {
    activationModal = ActivationContext(prefillEmail: email)
}

func dismissActivation() {
    activationModal = nil
}
```

`AppCoordinatorView` observe `DeeplinkHandler.shared.pendingIntent` và gọi `coordinator.presentActivation(email:)`. Mount thêm:

```swift
.fullScreenCover(item: $coordinator.activationModal) { ctx in
    ActivationView(viewModel: Container.shared.activationViewModel(ctx.prefillEmail))
}
```

---

### ActivationViewModel — State Machine

```
idle ──tap Activate──► loading ──success──► [routing]
                                └─error──► error(message) ──retry──► loading
```

```swift
@MainActor @Observable
final class ActivationViewModel: BaseViewModel {
    private(set) var state: ViewState<Void> = .idle
    var emailInput: String                          // pre-fill nếu có từ deeplink
    let isAutoFilled: Bool                          // true → field pre-filled

    func activate() async { ... }
    // success → coordinator.handleActivationSuccess()
}
```

---

## Post-Activation Routing

```swift
// Trong AppCoordinator:
func handleActivationSuccess() {
    dismissActivation()
    if onboardingProfile.onboarded {
        // Đã OB: lưu token mới → gọi GET /auth/me để refresh UserProfile (isPro)
        // RevenueCatManager.shared.syncPurchases() nếu cần đồng bộ RC
        // → ở lại Home, pro badge tự cập nhật
    } else {
        // Chưa OB: tiếp tục onboarding từ màn cố định
        // resumeOnboarding(fromScreenId: "<OB_SCREEN_ID_08>")
        // → OB questions → Loading → Home
    }
}
```

> ⚠️ `<OB_SCREEN_ID_08>` = screen ID của màn "How would you rate your current level?" trong remote config. Dev tra trong remote config JSON và hardcode.

---

## UX — ActivationView

**Layout theo Figma:**

```
┌─────────────────────────────────┐
│  [Mascot bên trái]              │
│  "Enter your email address      │
│   to active your subscription"  │
│                                 │
│  ┌─────────────────────────┐    │
│  │ Your email address      │    │  ← blank hoặc pre-fill từ deeplink
│  └─────────────────────────┘    │
│  Make sure you use the email    │
│  you registered with            │
│                                 │
│  [     Activate     ]           │
└─────────────────────────────────┘
```

**Error state (inline banner, không navigate):**
```
┌─────────────────────────────────┐
│ ⚠ We could not find the email   │  ← banner đỏ/cam phía trên
│   address                       │
│  ┌─────────────────────────┐    │
│  │ hieunc@apero.vn         │    │
│  └─────────────────────────┘    │
│  [     Submit     ]             │
└─────────────────────────────────┘
```

### Copy states

| State | Copy |
|---|---|
| Placeholder field | "Your email address" |
| Button (idle) | "Activate" |
| Button (loading) | Spinner inline |
| Error — email không tìm thấy | "We could not find the email address" |
| Error — đã kích hoạt rồi | "This email has already been activated on another device" |
| Error — network | "Connection error. Please try again." |

---

## Xử lý tất cả trạng thái app

| Trạng thái khi nhận deeplink | Hành động |
|---|---|
| App chưa cài (deferred) | Adjust → `ingestDeferred` → lưu `UserDefaults` → sau `silentLogin` present activation |
| App đang ở splash | Chờ `start()` xong → present activation |
| App đang ở onboarding | Present activation fullScreenCover lên trên |
| App đang ở main | Present activation fullScreenCover lên trên |

---

## Migration sang Token (thiết kế sẵn)

Khi BE sẵn sàng:
1. Deep link đổi param: `?email=` → `?token=`
2. `AppIntent.funnelfoxActivation` thêm case hoặc đổi associated value
3. API request body: `{ "token": "..." }` thay `{ "email": "..." }`
4. Validation thêm: token 1 lần + 24h expiry (do BE enforce)
5. **Không thay đổi** UI, routing, hay coordinator logic

---

## Checklist trước khi implement

- [ ] PM mở PR contract: `POST /auth/funnelfox/activate` vào `contracts/api/openapi.yaml`
- [ ] PM confirm `<OB_SCREEN_ID_08>` từ remote config JSON
- [ ] BE confirm Universal Link AASA file tại `https://app.languoso.ai/.well-known/apple-app-site-association`
- [ ] BE confirm error codes (`EMAIL_NOT_FOUND`, `ALREADY_ACTIVATED`)
- [ ] Dev đăng ký Universal Link domain trong Xcode (Associated Domains capability)
