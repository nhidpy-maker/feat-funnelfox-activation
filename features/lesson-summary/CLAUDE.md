# Lesson Summary feature — ngữ cảnh cho agent

Bạn CHỈ làm việc trên feature **Lesson Summary**. Đọc file này trước khi viết code.
Discord channel của feature: **#feat-lesson-summary**. File này được sinh ra từ SoT — coi như nguồn chuẩn.

## Đọc trước (contract — tuân theo, không tự bịa)
- API: `../../contracts/api/openapi.yaml`
- DB: `../../contracts/db/schema.sql`
- Design: `../../contracts/design/tokens.json`
- Từ vựng: `../../glossary.md`
- Cần build gì + chấm điểm: `./spec.md` (tiêu chí nghiệm thu CHÍNH LÀ cổng)

## Quy tắc
1. **Ở đúng phần việc của mình.** Chỉ động vào code Lesson Summary + flag `feature.lesson-summary`.
2. **Phụ thuộc vào contract, không phụ thuộc vào feature khác.** Thiếu contract → mở PR `contracts/`, đừng đi đường vòng.
3. **Tự kiểm thử khớp 1:1 với tiêu chí nghiệm thu.**
4. **Không hardcode giá trị design** — lấy từ `tokens.json`.
5. Build sau flag `feature.lesson-summary` để feature chưa xong vẫn ship dark được.

## Quy trình
- Branch `feat/lesson-summary-<desc>` → implement → test AC → PR → cổng CI → merge vào build.
