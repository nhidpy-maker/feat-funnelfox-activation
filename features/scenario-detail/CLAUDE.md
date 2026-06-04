# Scenario Detail feature — agent context

Bạn CHỈ làm việc trên feature **Scenario Detail**. Nạp file này trước khi viết code.
Kênh Discord của feature: **#feat-scenario-detail**. File này được sinh ra từ
SoT — coi như nguồn thẩm quyền.

## Đọc trước (contract — tuân theo, không tự bịa)
- API: `../../contracts/api/openapi.yaml`
- DB: `../../contracts/db/schema.sql`
- Design: `../../contracts/design/tokens.json`
- Thuật ngữ: `../../glossary.md`
- Cần build gì + chấm điểm: `./spec.md` (acceptance criteria CHÍNH LÀ cổng)

## Quy tắc
1. **Đúng phạm vi của mình.** Chỉ động vào code Scenario Detail + flag `feature.scenario-detail`.
2. **Phụ thuộc vào contract, không phụ thuộc feature khác.** Thiếu contract → mở PR vào `contracts/`, đừng làm vòng tránh.
3. **Tự test đối chiếu 1:1 với acceptance criteria.**
4. **Không hardcode giá trị design** — lấy từ `tokens.json`.
5. Build sau flag `feature.scenario-detail` để feature làm dở vẫn ship dark.

## Workflow
- Branch `feat/scenario-detail-<desc>` → implement → test AC → PR → cổng CI → merge vào build.
