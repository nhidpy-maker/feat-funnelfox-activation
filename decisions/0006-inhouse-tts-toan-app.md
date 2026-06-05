# 0006 — TTS dùng service in-house cho toàn app (bỏ TTS mặc định theo device)

- **Date:** 2026-06-05
- **Status:** accepted
- **Deciders:** hong_hongnt (đề xuất trong #feat-scenario-detail, áp toàn app)
- **Source:** discord msg 1512295819875979377

## Decision
Mọi nơi trong app phát audio sinh từ text dùng **service TTS in-house**, **không** còn
dùng TTS mặc định theo device nữa. Áp dụng toàn bộ app.

## Why
Nhất quán chất lượng/giọng đọc và kiểm soát được, thay vì phụ thuộc khả năng + giọng TTS
khác nhau của từng thiết bị.

## Consequences
- `features/scenario-detail/spec.md`: phần "fallback TTS on-device" của các bước
  (`situation → mission → quickLook → summary`) và audio chip vocab/phrase → fallback nay
  là TTS in-house, không phải TTS device.
- `features/quizz-practice/spec.md`: audio câu hỏi đang là "TTS on-device" → chuyển sang
  in-house TTS (xem "Câu hỏi mở" của spec đó).
- `features/ai-speaking/*` và mọi chỗ mascot đọc text: cùng dùng in-house TTS.
- ⚠️ Nếu service TTS in-house gọi qua **API endpoint mới**, cần PR contract (xem mục
  CONTRACT trong digest) — phần này PM/dev tự mở contract PR.
