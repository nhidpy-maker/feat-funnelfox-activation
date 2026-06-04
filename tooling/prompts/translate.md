Đây là tác vụ DỊCH repo SoT sang tiếng Việt. Bạn PHẢI sửa file tại chỗ (không phải mô tả).

## Dịch sang tiếng Việt TOÀN BỘ văn xuôi trong:
- `decisions/*.md`
- `features/*/spec.md` và `features/*/CLAUDE.md`
- `CONVENTIONS.md`
- `glossary.md` (dịch phần mô tả; GIỮ tên thuật ngữ)
- `reference/**/*.md` nếu còn tiếng Anh

## Trong `contracts/` (openapi.yaml, schema.sql, tokens.json):
CHỈ dịch comment/description. GIỮ NGUYÊN: đường dẫn endpoint, tên field/bảng/cột, giá trị
enum, kiểu dữ liệu, code, cấu trúc. (Dịch tên field = dev gọi sai API.)

## GIỮ TIẾNG ANH ở mọi nơi:
Tên file, đường dẫn endpoint, tên field/bảng/cột, tên flag (`feature.x`), ký hiệu code,
thuật ngữ kỹ thuật chuẩn (SSE, JWT, DI, SwiftUI, RevenueCat, OpenAPI, CEFR…). Giữ nguyên các
trích dẫn đường dẫn file nguồn `(src: …)`.

## TUYỆT ĐỐI KHÔNG đụng:
`raw/`, `tooling/`, `.github/`, `README.md`, `WORKFLOW.md`, `CONTRIBUTING.md`, `*-GUIDE.md`,
`reference/README.md` (đã tiếng Việt).

## Cách dịch
- Giữ nguyên cấu trúc heading, bảng, checklist, code block.
- Văn phong tự nhiên, gọn, đúng giọng tài liệu kỹ thuật tiếng Việt. Không dịch word-by-word.
- Sửa TẠI CHỖ từng file. Đây là việc bắt buộc phải chỉnh sửa, không bỏ qua file nào còn tiếng Anh.

## Output (in ra stdout)
Tóm tắt ngắn: đã dịch những nhóm file nào, file nào bỏ qua (đã VN sẵn).
