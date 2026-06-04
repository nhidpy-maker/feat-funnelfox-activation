# Hệ thống AI Product — Repo Nguồn Sự Thật (SoT)

Repo này là **nguồn sự thật duy nhất (Source of Truth)** cho một app. Nó vừa là thứ con
người đọc, vừa là thứ Claude Code / agent nạp vào trước khi viết code. Chat của team chảy
vào đây tự động; **không gì thay đổi SoT cho tới khi PM duyệt một Pull Request.**

Đây đồng thời là **template tái dùng**: phần khung (`WORKFLOW.md`, `CONTRIBUTING.md`,
`templates/`, `tooling/`) là chung — copy cả repo cho app khác. Phần `contracts/`,
`features/`, `decisions/`, `glossary.md` là **ví dụ thật của app Languoso** để team thấy
"làm xong trông thế nào". Mọi chi tiết app (API, backend, schema, design) đều thay được.

## Luật cốt lõi
> **Lưu QUYẾT ĐỊNH và HỢP ĐỒNG, không lưu thảo luận.** Chat thô nằm ở `raw/` chỉ để truy
> nguồn. Agent không bao giờ đọc `raw/` để hành động.

## Luồng chảy
```
 Chat Discord ─bot→ raw/*.jsonl ─digest(claude -p)→ sửa SoT trên 1 nhánh
        → mở PR → ping PM ở #sot-review → PM merge → SoT cập nhật
        → agent của feature nạp SoT mới và build
```

## Hai repo, hai việc (đừng nhầm)
| | **repo này** (SoT / "bộ não") | **repo app** (sản phẩm) |
|---|---|---|
| Chứa | spec, hợp đồng, quyết định, glossary | code Swift/backend thật, test, build |
| Trả lời | **làm gì**, theo **hợp đồng nào** | **làm ra sao** |
| Người gác cổng | **bạn (PM)** | bạn / tech lead |
| Agent | **digest** (cập nhật bộ não) | **feature agent** (viết code) |

Dây nối: dev mở repo app rồi bảo Claude Code nạp `features/<tên>/CLAUDE.md` từ repo này — đó
là ngữ cảnh (spec + contracts) để build.

## Bản đồ repo
```
contracts/        hợp đồng dùng chung — PM gác cổng (CODEOWNERS). Feature dựa vào ĐÂY, không dựa vào nhau.
features/<tên>/   spec.md (PM sở hữu, = cổng CI) + CLAUDE.md (ngữ cảnh agent)
decisions/        quyết định đánh số, đã chốt, kèm "vì sao" + id tin nhắn nguồn
reference/        knowhow tham khảo từ R&D — KHÔNG ràng buộc (khác contracts/)
glossary.md       từ vựng dùng chung
raw/              chat đã bắt (chỉ để truy nguồn)
templates/        copy để tạo feature / decision mới
tooling/          cỗ máy Python (bot + digest + harvest + tự mở PR) — xem tooling/README.md
.github/          CODEOWNERS (cổng) + CI + mẫu PR
```

## Bắt đầu từ đâu
1. `CHAT-GUIDE.md` — **(cả team)** cách chat để hệ thống tự ghi nhớ quyết định.
2. `DEV-GUIDE.md` — **(dev)** cách dùng SoT này để build 1 feature với Claude Code.
3. `PO-GUIDE.md` — **(PO/PM)** duyệt PR, viết spec, làm feature v2, gác cổng contract.
4. `WORKFLOW.md` — vòng vận hành hằng ngày + cách feature ship song song vào một build.
5. `CONTRIBUTING.md` — luật PR + quy trình đổi contract.
6. `tooling/README.md` — chạy bot + digest, và triển khai.
7. `features/lesson/` — một feature ví dụ đầy đủ.

## Vai trò
- **PM** — merge mọi PR vào SoT; người gác cổng duy nhất của `contracts/`; sở hữu `features/*/spec.md`.
- **Dev + Claude Code** — mỗi feature một cặp; build trong nhánh, tự test theo acceptance
  criteria của spec, merge vào một build.
- **Digest agent** — chạy theo lịch; biến chat thành PR đề xuất cho SoT. Không bao giờ sửa contracts.
