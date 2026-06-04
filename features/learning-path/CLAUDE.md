# Learning Path feature — ngữ cảnh cho agent

Bạn CHỈ làm việc trên feature **Learning Path**. Đọc file này trước khi viết code.
File này được sinh ra từ SoT — coi như nguồn chuẩn. ⚠️ Đây là **engine BE/AI** (sinh & cập nhật lộ trình),
phần lớn còn là **design intent (BA spec)** — đối chiếu `decisions/0004-learning-engine-logic.md` trước khi build.

## Đọc trước (contract — tuân theo, không tự bịa)
- API: `../../contracts/api/openapi.yaml` (thật: `POST /learning/onboarding`, `GET /learning/lessons`, `GET /auth/me`)
- DB: `../../contracts/db/schema.sql` (domain `LearningPath*`; mục **PROPOSED BACKEND** cho `user_wins`/`level_check_history`/JSON state)
- Design: `../../contracts/design/tokens.json`
- Từ vựng: `../../glossary.md`
- Cần build gì + chấm điểm: `./spec.md` (tiêu chí nghiệm thu CHÍNH LÀ cổng)

## Quy tắc
1. **Ở đúng phần việc của mình.** Chỉ động vào code Learning Path engine + flag `feature.learning-path`.
   Render path/node UI thuộc `home`; badge/streak/checkpoint bubble thuộc `gamification` — phối hợp qua PR `contracts/`.
2. **Phụ thuộc vào contract, không phụ thuộc vào feature khác.** Thiếu contract → mở PR `contracts/`, đừng đi đường vòng.
3. **LLM không sáng tác content text** — chỉ pick (Mode A) / ráp element (Mode B). Mọi item có `source_element_id`.
4. **Tự kiểm thử khớp 1:1 với tiêu chí nghiệm thu.** Mọi LLM call phải có fallback rule-based.
5. Build sau flag `feature.learning-path` để feature chưa xong vẫn ship dark được.

## Quy trình
- Branch `feat/learning-path-<desc>` → implement → test AC → PR → cổng CI → merge vào build.
