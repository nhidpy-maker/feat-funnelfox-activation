# Feature: Language

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.language`
> Discord channel: **#feat-language**
> PM sở hữu file này. Digest agent có thể bổ sung/điều chỉnh từ các quyết định chat trong
> #feat-language; mọi thay đổi đều qua PR bạn duyệt.
> _Folder mới được tạo bởi đợt harvest. Phần thân được reverse-engineer từ
> `Presentation/Main/Language/*` (src: IIP505)._

## Mục đích
Một **picker có tìm kiếm** để chọn ngôn ngữ Target hoặc Native, và lưu lựa chọn
**ngôn ngữ native** vào profile người dùng. Được push từ Setting.

## Trong phạm vi
- Render một danh sách lọc được (`LanguageSearchBar` + so khớp bỏ dấu) của hoặc target hoặc native language, theo `LanguageType`. (src: `LanguageSettingViewModel.swift`)
- Chọn một hàng sẽ xác nhận ngay: nếu có thay đổi VÀ type là `.native`, lưu qua API cập nhật profile (chỉ `nativeLocale`); khi thành công thì truyền lựa chọn ngược về `SettingViewModel` và pop. Lựa chọn không thay đổi hoặc thuộc **phía target** thì bỏ qua API.
- Loading overlay khi lưu; alert lỗi khi thất bại; empty state "No results"; xử lý chiều cao bàn phím.

## Ngoài phạm vi (do nơi khác sở hữu)
- Màn settings khởi chạy nó → `setting`. Lựa chọn ngôn ngữ lúc onboarding → `onboarding`.

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → `PATCH /auth/me` (gửi `nativeLocale`; tập giá trị cho phép là enum `NativeLocale` rộng hơn, không phải `L1Language`). Target language không bao giờ gọi API trong v1.
- `contracts/db/schema.sql` → `User` (`nativeLocale`); `LanguageItem` / `LanguageType` trong bộ nhớ.
- `contracts/design/tokens.json` → `color.semantic`, brand ramp.

## Tiêu chí nghiệm thu  (← đây là cổng CI)
- [ ] AC1: Danh sách lọc theo query (bỏ dấu); empty state "No results" khi không khớp gì.
- [ ] AC2: Chọn một **native** language có thay đổi sẽ gọi `PATCH /auth/me` kèm `nativeLocale`, hiển thị loading overlay, và khi thành công thì truyền về + pop.
- [ ] AC3: Chọn target language (v1 = chỉ English) **không** gọi API.
- [ ] AC4: API thất bại thì hiện alert lỗi và giữ nguyên màn hình.

## Câu hỏi còn mở
- V1 ship target language **chỉ English** (`confirmSelection` short-circuit với `.target`). Khi nào mở thêm target language khác?
- Các file `Language/Components/Target*` là UI sửa target được tái dùng bởi `TargetModifyBottomSheet` của Report — giữ trong feature này hay chuyển sang `report`?
