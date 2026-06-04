# Lesson feature — ngữ cảnh cho agent

Bạn CHỈ làm việc trên feature **Lesson**. Đây là ngữ cảnh bạn nạp trước khi viết code.
File này được sinh ra từ SoT — coi như nguồn chuẩn.

## Đọc trước (các contract bạn phải tuân theo — không bao giờ tự bịa)
- API: `../../contracts/api/openapi.yaml` (dùng `GET /learning/lessons`, `GET /learning/lessons/{id}`)
- DB: `../../contracts/db/schema.sql` (các domain entity `Lesson`, `LessonDetail`, `LessonStatus`, `LessonScore`)
- Design: `../../contracts/design/tokens.json`
- Từ vựng: `../../glossary.md`
- Cần build gì + cách chấm điểm: `./spec.md` (tiêu chí nghiệm thu CHÍNH LÀ cổng)

## Quy tắc
1. **Ở đúng phần việc của mình.** Chỉ động vào code Lesson + flag `feature.lesson` của feature này.
   Các màn hình hướng tới người dùng (Home roadmap, Scenario Detail, AI Speaking, Quiz, Summary)
   thuộc feature khác — thay đổi shape thì phối hợp qua PR `contracts/`, không sửa trực tiếp.
2. **Phụ thuộc vào contract, không phụ thuộc vào feature khác.** Nếu contract thiếu thứ bạn cần,
   DỪNG và mở PR contract; đừng đi đường vòng.
3. **Tự kiểm thử khớp với tiêu chí nghiệm thu.** Viết test ánh xạ 1:1 với AC1–AC5
   trong spec.md. Build sẽ không nhận branch của bạn cho tới khi test xanh + bộ test toàn cục vẫn xanh.
4. **Không hardcode giá trị design.** Lấy từ `tokens.json`.
5. Build sau flag `feature.lesson` để Lesson chưa xong vẫn ship dark được.

## Quy trình cho feature này
- Branch: `feat/lesson-<short-desc>` tách từ main của repo app.
- Implement → viết/chạy test AC → mở PR → CI chạy cổng → merge vào build.
