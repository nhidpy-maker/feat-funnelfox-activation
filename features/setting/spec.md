# Feature: Setting

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.setting`
> Kênh Discord: **#feat-setting**
> PM sở hữu file này. Digest agent có thể bổ sung/chỉnh sửa từ các quyết định trong chat ở
> #feat-setting; mọi thay đổi đều đi qua một PR do bạn phê duyệt.
> _Folder mới do đợt harvest tạo — feature đã tồn tại trong code nhưng chưa có folder SoT.
> Phần thân được dựng ngược từ `Presentation/Main/Setting/*` (src: IIP505)._

## Mục đích
Màn **cài đặt tài khoản** — trạng thái Pro-plan, chọn ngôn ngữ target/native, và các link
pháp lý. Vào từ tab Report (không phải một tab riêng).

## Trong phạm vi
- `ProPlanCardView` ("You're using Pro Plan") với action Go-Pro → `paywallGate.show(.settings)`. (src: `SettingView.swift`)
- `SettingGroupView` gồm 4 dòng: **Target Language** + **Native Language** (mỗi dòng hiện giá trị hiện tại và push Language picker), **Privacy Policy**, **Terms of Service** (mở URL ngoài qua `AppLinks`).
- Giữ id ngôn ngữ target/native hiện tại và resolve tên hiển thị; `selectLanguage` cập nhật selection in-memory dùng xuyên suốt stack Report.

## Ngoài phạm vi (thuộc nơi khác)
- Bản thân language picker → `language`. Paywall → `monetization`. Dashboard report → `report`.

## Các contract feature này phụ thuộc
- `contracts/api/openapi.yaml` → không trực tiếp (network xảy ra trong Language picker / paywall). Link ngoài: URL privacy + terms (`Core/Utils/AppConstants.swift`).
- `contracts/db/schema.sql` → không (in-memory `LanguageItem` / `LanguageType`).
- `contracts/design/tokens.json` → `color.component.badge` (pro), `color.semantic`.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Cả bốn dòng render; các dòng ngôn ngữ hiện selection hiện tại và push picker.
- [ ] AC2: Go-Pro mở paywall tại placement `settings`.
- [ ] AC3: Privacy / Terms mở đúng URL ngoài.

## Câu hỏi mở
- `SettingViewModel.isPro = false` và copy tĩnh "You're using Pro Plan" đang **hardcode** — nối vào entitlement thật (`monetization`)?
- Id ngôn ngữ mặc định `"US"` đang hardcode/in-memory (không persist/fetch) — nạp từ profile?
