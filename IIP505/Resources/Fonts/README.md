# Fonts

Đặt 4 file Bricolage Grotesque vào thư mục này (cùng cấp với README):

- `BricolageGrotesque-Regular.ttf`
- `BricolageGrotesque-Medium.ttf`
- `BricolageGrotesque-SemiBold.ttf`
- `BricolageGrotesque-Bold.ttf`

Tải tại: https://fonts.google.com/specimen/Bricolage+Grotesque (chọn 4 weight static).

Project dùng `PBXFileSystemSynchronizedRootGroup` nên Xcode sẽ tự pick up file mới và copy vào bundle. Không cần thao tác thêm trên `project.pbxproj`.

PostScript names khai báo trong `AppFont.swift` đã khớp với tên file Google Fonts cấp. Nếu app báo "font not found", verify bằng đoạn debug trong Verification của plan.
