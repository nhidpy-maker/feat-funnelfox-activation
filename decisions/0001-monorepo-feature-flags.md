# 0001 — Một monorepo iOS, các feature là module gated bằng flag

- **Date:** 2026-06-04
- **Status:** accepted
- **Deciders:** trungpt (PM)
- **Source:** thảo luận thiết kế hệ thống ban đầu

## Decision
English Tutor được phát hành dưới dạng **một monorepo**. Onboarding, Home, Lesson, Report
là các module bên trong một app, mỗi module nằm sau một feature flag (`feature.<name>`), mỗi
module có context riêng tại `features/<name>/CLAUDE.md`. Một build = một release train.

## Why
Trước đây code bị tách ra 3 project iOS riêng biệt (`english-tutor-app`,
`english-tutor-onboarding`, `english-tutor-home`) — điều đó biến việc "mọi feature đều commit
vào một build" thành công việc ghép tay thủ công. Các module gated bằng flag cho phép các team
phát triển song song rồi merge vào chung một build; feature làm dở vẫn ship được dưới dạng tắt (ship dark).

## Consequences
- Migration làm theo từng bước: dựng SoT trước, gộp các project Xcode về chung một
  workspace, thêm flag, rồi modular hoá từng feature một.
- Các interface dùng chung chuyển sang `contracts/` (do PM kiểm soát) để các team song song không đụng nhau.

## Provenance
Đây là một quyết định mẫu đã được dựng sẵn. Các quyết định thật do digest agent viết sẽ
trích dẫn các discord message id đã tạo ra chúng, ví dụ `(source: discord msg 1182…)`.
