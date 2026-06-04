# Feature: <NAME>

> **Owner (PM):** <ai> · **Status:** draft|active|done · **Current version:** v1 · **Flag:** `feature.<name>`

## Mục đích
<một đoạn: người dùng nhận được gì — mô tả TRẠNG THÁI ĐÍCH hiện tại (version mới nhất)>

## Trong phạm vi
- <gạch đầu dòng>

## Ngoài phạm vi (do nơi khác sở hữu)
- <gạch đầu dòng → feature nào sở hữu>

## Contract mà feature này phụ thuộc
- `contracts/api/openapi.yaml` → <endpoints>
- `contracts/db/schema.sql` → <tables>
- `contracts/design/tokens.json`

## Tiêu chí nghiệm thu  (← cổng CI)
- [ ] AC1: <hành vi quan sát được, kiểm thử được>
- [ ] AC2: ...

## Câu hỏi còn mở
- <những điểm chưa quyết, để digest chốt từ chat>

## Versions / Changelog
> Spec ở trên luôn mô tả **version mới nhất**. Mục này giữ vết v1 → v2 → … (vì sao đổi).
> Bản cũ KHÔNG cần file riêng — lịch sử git đã giữ. Mỗi version lớn nên kèm 1 file `decisions/`.

| Version | Flag | Trạng thái | Tóm tắt thay đổi | Decision |
|---|---|---|---|---|
| v1 | `feature.<name>` | shipped/dev | bản đầu | — |
| v2 | `feature.<name>_v2` | draft/A-B/dev | <khác v1 chỗ nào> | `decisions/00NN-<name>-v2.md` |
