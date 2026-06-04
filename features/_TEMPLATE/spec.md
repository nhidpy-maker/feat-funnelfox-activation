# Feature: <NAME>

> **Owner (PM):** <who> · **Status:** draft|active|done · **Current version:** v1 · **Flag:** `feature.<name>`

## Purpose
<one paragraph: what the user gets — mô tả TRẠNG THÁI ĐÍCH hiện tại (version mới nhất)>

## In scope
- <bullet>

## Out of scope (owned elsewhere)
- <bullet → which other feature owns it>

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → <endpoints>
- `contracts/db/schema.sql` → <tables>
- `contracts/design/tokens.json`

## Acceptance criteria  (← the CI gate)
- [ ] AC1: <observable, testable behaviour>
- [ ] AC2: ...

## Open questions
- <undecided things for the digest to resolve from chat>

## Versions / Changelog
> Spec ở trên luôn mô tả **version mới nhất**. Mục này giữ vết v1 → v2 → … (vì sao đổi).
> Bản cũ KHÔNG cần file riêng — lịch sử git đã giữ. Mỗi version lớn nên kèm 1 file `decisions/`.

| Version | Flag | Trạng thái | Tóm tắt thay đổi | Decision |
|---|---|---|---|---|
| v1 | `feature.<name>` | shipped/dev | bản đầu | — |
| v2 | `feature.<name>_v2` | draft/A-B/dev | <khác v1 chỗ nào> | `decisions/00NN-<name>-v2.md` |
