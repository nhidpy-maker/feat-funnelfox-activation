# <NAME> feature — ngữ cảnh cho agent

Bạn CHỈ làm việc trên feature **<NAME>**. Đọc file này trước khi viết code.

## Đọc trước (contract — tuân theo, không tự bịa)
- API: `../../contracts/api/openapi.yaml` → <endpoints>
- DB: `../../contracts/db/schema.sql` → <tables>
- Design: `../../contracts/design/tokens.json`
- Từ vựng: `../../glossary.md`
- Cần build gì + chấm điểm: `./spec.md`

## Quy tắc
1. Ở đúng phần việc của mình — chỉ động vào code <NAME> + flag `feature.<name>`.
2. Phụ thuộc vào contract, không phụ thuộc vào feature khác. Thiếu contract → mở PR contract, đừng đi đường vòng.
3. Tự kiểm thử khớp 1:1 với tiêu chí nghiệm thu.
4. Không hardcode giá trị design — dùng `tokens.json`.
5. Build sau flag `feature.<name>` để có thể ship dark.

## Quy trình
- Branch `feat/<name>-<desc>` → implement → test AC → PR → cổng CI → merge vào build.
