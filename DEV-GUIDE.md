# DEV-GUIDE — dev dùng SoT này để build feature

> Dành cho dev (+ Claude Code). `CHAT-GUIDE.md` là cho cả team khi chat; file này là
> cách **dev biến spec trong SoT thành code**.

## Cốt lõi: 2 repo, đối xử khác nhau
| Repo | Là gì | Dev làm gì |
|---|---|---|
| **App repo** (`vsl-app-iip505-languoso`) | Code Swift thật, build ra app | **VIẾT code** ở đây |
| **SoT repo** (repo này) | Spec + hợp đồng API/DB/design + quy ước code | **CHỈ ĐỌC** (trừ khi đổi contract) |

SoT với dev = "tờ đề bài + sách luật + tài liệu API". **Không code vào SoT.**

## Bước 0 — làm 1 lần: clone cạnh nhau
```
~/work/
  vsl-app-iip505-languoso/     ← code app
  english-tutor-context/       ← SoT (repo này)
```

## Làm 1 feature (ví dụ: Report)

**1. Đọc đề bài** — mở `features/report/spec.md`:
- Feature làm gì, dùng contract nào, và **Acceptance criteria (AC1…N)** = "làm xong nghĩa là gì".

**2. Tạo nhánh trong repo APP** (không phải SoT):
```
cd ~/work/vsl-app-iip505-languoso
git checkout -b feat/report
```

**3. Mở Claude Code trong repo app, chỉ nó đọc SoT:**
```
claude
> Đọc ~/work/english-tutor-context/features/report/CLAUDE.md,
  CONVENTIONS.md và contracts/api/openapi.yaml.
  Làm feature Report đúng spec đó, đúng convention, sau feature flag,
  viết test cho từng acceptance criteria.
```
Claude đọc spec + API thật + quy ước → **viết code Swift vào repo app**. Không bịa API, không lệch style.

**4. Self-test + PR trong repo APP** — chạy test theo AC, mở PR để merge vào build.

**5. (Trường hợp duy nhất ghi vào SoT) Cần đổi contract** — vd API thiếu field:
- Mở PR nhỏ vào `contracts/` của repo SoT → PO duyệt → rồi mới code theo contract mới.
- **Đừng tự chế API/field** rồi code luôn — feature khác cũng dựa vào contract đó.

## Luật vàng cho dev
1. **Mỗi feature đọc đúng `features/<tên>/CLAUDE.md`** trước khi code — đó là ngữ cảnh chuẩn.
2. **Phụ thuộc `contracts/`, không phụ thuộc feature khác.** Cần thứ feature khác có → đổi contract, không thò tay vào code họ.
3. **Theo `CONVENTIONS.md`** (kiến trúc, naming, DI, branch iOS…). 
4. **Acceptance criteria là cổng** — code chưa pass AC thì chưa xong.
5. **Không hardcode** màu/spacing — đọc `contracts/design/tokens.json`.
6. **`reference/` chỉ để tham khảo**, KHÔNG phải hợp đồng — đừng code theo nó mà không hỏi PO.

## Hỏi nhanh SoT (onboarding người mới / tra cứu)
```
cd ~/work/english-tutor-context && claude
> "API chấm điểm là gì? Feature Report dùng endpoint nào?"
```
→ Trả lời tức thì từ chính SoT, khỏi đi hỏi người khác.
