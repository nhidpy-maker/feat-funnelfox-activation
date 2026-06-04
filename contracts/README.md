# contracts/ — interface dùng chung, do PM kiểm soát 🔒

**Đây là thứ duy nhất mọi feature đều phụ thuộc vào — và cũng là thứ duy nhất
không feature nào được phép tự ý thay đổi.** Các feature phụ thuộc vào `contracts/`,
không phụ thuộc lẫn nhau. Chính điều này cho phép nhiều team feature cùng AI của họ
phát triển song song mà không đụng nhau.

## Có gì ở đây
- `api/openapi.yaml` — contract HTTP. Mô tả **mọi** backend host trong một spec duy nhất
  (ví dụ English Tutor có hai host: API chatbot mới và host learning-path cũ).
- `db/schema.sql` + `db/migrations/` — contract dữ liệu.
- `design/tokens.json` — contract thiết kế (nguồn sự thật từ Figma, đã export).

## Cổng kiểm soát
`.github/CODEOWNERS` bắt buộc mọi PR đụng vào `contracts/**` đều **phải được PM review**
trước khi merge — tự động, áp dụng cho tất cả, kể cả agent. Digest agent bị cấm tuyệt đối
chỉnh sửa thư mục này; nó chỉ *gắn cờ* những thay đổi cần thiết.

## Cách thay đổi một contract
1. Một feature dev (hoặc PM) mở PR sửa file ở đây, kèm "why" rõ ràng và các feature
   downstream bị ảnh hưởng.
2. PM review. Vì đây là interface dùng chung, PM kiểm tra không có feature nào đang
   làm dở bị vỡ.
3. Merge → ở lần pull tiếp theo, `CLAUDE.md` của mọi feature sẽ import contract mới.

Hãy coi các file này như API có version: thay đổi kiểu cộng thêm (additive) thì rẻ;
thay đổi gây phá vỡ (breaking) thì cần một migration note và phải báo trước cho các
team feature bị ảnh hưởng.
