# Phím tắt hay dùng trong Xcode

## Điều hướng (Navigation)

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + Shift + O` | Mở file nhanh (Open Quickly) |
| `Cmd + Shift + J` | Hiện file hiện tại trong Navigator |
| `Cmd + 1..9` | Chuyển sang tab Navigator (Project, Source Control, ...) |
| `Ctrl + 1..6` | Chuyển tab Editor (Standard, Assistant, ...) |
| `Cmd + L` | Nhảy tới dòng cụ thể |
| `Ctrl + 6` | Mở danh sách method/property trong file hiện tại |
| `Cmd + Click` | Nhảy tới định nghĩa (Jump to Definition) |
| `Ctrl + Cmd + Left/Right` | Quay lại / Tiến tới file trước |
| `Cmd + T` | Mở tab mới |
| `Cmd + W` | Đóng tab hiện tại |

---

## Build & Run

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + R` | Build và Run |
| `Cmd + B` | Build |
| `Cmd + .` | Dừng Run |
| `Cmd + Shift + K` | Clean Build Folder |
| `Cmd + U` | Run Unit Tests |
| `Ctrl + Cmd + U` | Run UI Tests |
| `Cmd + Shift + U` | Test hiện tại đang được chọn |

---

## Chỉnh sửa code (Editing)

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + /` | Comment / Uncomment dòng hiện tại |
| `Cmd + ]` | Thụt lề phải (Indent) |
| `Cmd + [` | Thụt lề trái (Unindent) |
| `Esc` | Mở / đóng danh sách gợi ý (Code Completion) |
| `Ctrl + Space` | Kích hoạt Code Completion thủ công |
| `Ctrl + I` | Re-indent — chỉ chỉnh thụt lề, **không** format dấu cách/xuống dòng |
| `Cmd + Shift + F` | Tìm kiếm toàn project (Find in Project) |
| `Cmd + F` | Tìm kiếm trong file |
| `Cmd + G` | Tìm kết quả tiếp theo |
| `Cmd + Shift + G` | Tìm kết quả trước |
| `Cmd + E` | Dùng đoạn đang chọn để tìm kiếm |
| `Cmd + D` | Chọn thêm từ trùng tiếp theo (multi-cursor) |
| `Ctrl + Shift + Click` | Thêm con trỏ (multi-cursor thủ công) |
| `Option + Up/Down` | Di chuyển dòng lên/xuống |
| `Cmd + Option + [` / `]` | Di chuyển dòng lên/xuống (cách khác) |
| `Cmd + Delete` | Xóa cả dòng |

---

## Refactoring

| Phím tắt | Chức năng |
|----------|-----------|
| `Ctrl + M` | Format code (Editor > Structure) |
| `Cmd + Shift + A` | Mở Actions menu (Rename, Extract, ...) |
| Chuột phải > Refactor | Rename toàn project, Extract to Method/Variable |

---

## Debug

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + \` | Thêm / Xóa Breakpoint |
| `Cmd + Y` | Bật / Tắt tất cả Breakpoint |
| `F6` | Step Over |
| `F7` | Step Into |
| `F8` | Step Out |
| `Ctrl + Cmd + Y` | Tiếp tục chạy (Continue) |
| `Cmd + Shift + Y` | Ẩn / Hiện Debug Area |

---

## Interface / Layout

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + 0` | Ẩn / Hiện Navigator (trái) |
| `Cmd + Option + 0` | Ẩn / Hiện Inspector (phải) |
| `Cmd + Shift + Y` | Ẩn / Hiện Debug Area (dưới) |
| `Cmd + Enter` | Chuyển sang Standard Editor |
| `Cmd + Option + Enter` | Mở Assistant Editor |
| `Cmd + Option + Shift + Enter` | Mở Preview (SwiftUI) |

---

## SwiftUI Preview

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + Option + P` | Resume / Refresh Preview |
| `Cmd + Option + Shift + Enter` | Mở Preview bên cạnh |
| `Ctrl + Option + Click` | Inspect element trong Preview |

---

## Source Control

| Phím tắt | Chức năng |
|----------|-----------|
| `Cmd + Option + C` | Commit |
| `Cmd + Option + X` | Discard Changes |
| `Cmd + 2` | Mở Source Control Navigator |

---

## Mẹo nhanh

- **Snippets**: Gõ `for`, `if`, `guard`, `switch`... rồi nhấn `Enter` để dùng code snippet có sẵn.
- **Fix-it**: Khi có lỗi, nhấn `Cmd + '` để nhảy tới lỗi tiếp theo, nhấn vào bóng đèn hoặc `Option + Enter` để áp dụng Fix-it.
- **Open Quickly** (`Cmd + Shift + O`): Tìm file, class, method, symbol rất nhanh mà không cần dùng chuột.
- **Jump to Definition** (`Cmd + Click`): Xem định nghĩa của bất kỳ symbol nào ngay lập tức.
- **Code Completion** (`Esc`): Xcode tự gợi ý khi gõ, nếu danh sách tự đóng thì nhấn `Esc` để mở lại. Tương đương `Ctrl + Space` trong Android Studio.
- **Format code**: `Ctrl + I` chỉ chỉnh indent (thụt lề), **không** format toàn diện như Android Studio. Muốn format cả dấu cách, trailing comma, v.v. cần dùng tool ngoài như **SwiftFormat** hoặc **swift-format** (tích hợp qua Build Phase hoặc Xcode extension).
