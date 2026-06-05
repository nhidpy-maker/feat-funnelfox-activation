# WIRING-APP-BRIEF — nối SoT vào repo app (cho dev lead)

> Brief PM gửi dev lead để thực hiện kết nối giữa **SoT** (repo này) và **repo code app**
> (`vsl-app-iip505-languoso`). 3 mức, từ nhẹ → sâu. Quy trình làm app + test: `APP-WORKFLOW.md`.

---

## Bối cảnh (30 giây)
Team có một **Source of Truth (SoT)** — 1 git repo chứa spec từng feature, **contract** (API/DB/design),
quyết định sản phẩm (tiếng Việt). SoT được cập nhật tự động từ chat Discord (PM duyệt qua PR).
Mục tiêu: **dev và Claude Code build từ một nguồn chuẩn duy nhất** — hết đi tìm spec mỗi nơi một kiểu,
hết bịa API, hết lệch nhau giữa các feature. Việc còn lại: nối SoT vào repo app theo 3 mức.

---

## Mức 1 — Con trỏ tới SoT  *(nhẹ, làm trước — ~15 phút, rủi ro 0)*
**Là gì:** thêm 1 khối vào `CLAUDE.md` của repo app: "trước khi code feature X, đọc
`Sot/features/X/CLAUDE.md` + `Sot/contracts/`". **Không đụng code app.**

**Dev lead làm:**
- Clone SoT cạnh repo app (hoặc làm Mức 2 luôn).
- Thêm khối "Source of Truth" vào `CLAUDE.md` app (PM/Claude soạn sẵn được).

**Vì sao đáng:** Claude Code trong repo app tự đọc spec/contract đúng → code khớp API/convention,
người mới onboard nhanh. Gần như free.

---

## Mức 2 — Submodule (ghim SoT vào repo app)
**Là gì:** thêm SoT làm **git submodule** (`Sot/`) trong repo app → SoT luôn có sẵn, **ghim đúng
version**, CI đọc được. SoT đổi → bump con trỏ submodule (1 dòng).

**Dev lead làm:**
- `git submodule add <sot-url> Sot` + commit.
- Quy ước: update submodule ref khi cần spec/contract mới nhất.

**Vì sao đáng:** spec/contract đi kèm đúng phiên bản với code (checkout commit cũ → spec đúng đời đó).
Tiền đề cho Mức 3.

---

## Mức 3 — Contract sinh ra code + CI ép  *(đích cuối, làm dần)*
**Là gì:** biến `contracts/` thành **ràng buộc cứng** — sinh code từ contract, lệch là **CI đỏ**.
- `contracts/design/tokens.json` → generate `AppTokens.swift` (thay `AppColor.swift`/`AppFont.swift`
  viết tay). CI fail nếu file generate ≠ tokens.
- `contracts/api/openapi.yaml` → generate API client/model (swift-openapi-generator).
- Acceptance Criteria trong spec → test (XCTest).

**⚠️ Điều kiện tiên quyết (repo app hiện chưa có):**
1. **Dựng test target** (XCTest) cho `IIP505.xcodeproj` — hiện `CLAUDE.md` ghi `xcodebuild test` sẽ fail.
2. **Dựng CI** (GitHub Actions: `xcodebuild build` + `test` mỗi PR) — hiện chưa có `.github/workflows`.

**Vì sao đáng:** sau Mức 3, dev không thể lệch API/design mà CI không bắt; design token 1 nguồn duy nhất;
AI sinh code có lưới an toàn. Đây cũng là **test + CI mà repo nên có sẵn** dù không vì SoT.

---

## Đề xuất lộ trình
- **Mức 1 + 2: tuần này** (nhẹ, không đụng logic app).
- **Mức 3: kế hoạch riêng** — vì cần dựng test target + CI trước (tiện thể nâng chất lượng repo).

## Điểm thuyết phục
- Mức 1–2 gần như **free + không rủi ro**.
- Mức 3 mang lại **test + CI mà repo đằng nào cũng cần** — SoT chỉ là lý do tốt để làm sớm.

## Câu hỏi cho dev lead
- Có vướng gì về **submodule** hay **codegen** (tokens/openapi) không?
- Ưu tiên dựng **test target + CI** khi nào?
