# Feature: Splash

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.splash`
> Kênh Discord: **#feat-splash**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-splash; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Folder mới do đợt harvest tạo. Phần thân được dựng ngược từ
> `Presentation/Splash/SplashView.swift` + `Main/Navigation/AppCoordinator.swift` (src: IIP505)._

## Mục đích
**Màn khởi động** có thương hiệu, hiển thị trong khi app âm thầm xác thực và quyết định
route tới Onboarding hay tab chính. Đây là stage đầu tiên của app (`AppCoordinator.Stage.splash`).

## Trong phạm vi
- Chỉ mang tính hiển thị: nền xanh, ảnh hero "Mascot" (có fallback SF-Symbol bằng code nếu thiếu asset), tag "Made with ♥ by Apero", và một spinner; animation spring khi vào. (src: `SplashView.swift`)
- **Logic routing nằm trong `AppCoordinator.start()`** (không ở view): delay tối thiểu ~1.5s, prompt ATT (`AdjustManager.requestAttAndWait`), **silent login**, rồi `stage = onboarded ? .main : .onboarding`. `AppCoordinatorView` đổi Splash sang `OnboardingRoot` hoặc `MainTabView`.

## Ngoài phạm vi (thuộc nơi khác)
- Onboarding → `onboarding`. Tab chính → `home`/`explore`/`report`. Attribution/ATT → `Tracking/AdjustManager` (hạ tầng dùng chung). Auth token → `Data/TokenStorage`.

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → gián tiếp `POST /auth/login` (silent login khôi phục token từ Keychain, không thì login bằng device-id). Bản thân view không gọi gì.
- `contracts/db/schema.sql` → `AuthSession`, `User` (do coordinator dùng, không phải view).
- `contracts/design/tokens.json` → brand ramp (nền).

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Splash hiện trong một khoảng delay tối thiểu trong khi silent login + ATT hoàn tất.
- [ ] AC2: Sau bootstrap, route tới Onboarding nếu chưa onboarded, ngược lại tới tab chính.
- [ ] AC3: Thiếu asset mascot thì fallback sang composite SF-Symbol mà không crash.

## Câu hỏi mở
- `onTryAgain` của sheet "No Internet" toàn cục (wired ở `AppCoordinatorView`) là stub rỗng — Splash/bootstrap có nên hỗ trợ retry khi mất mạng?
