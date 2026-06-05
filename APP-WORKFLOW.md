# APP-WORKFLOW — quy trình làm app + test (Loop B)

> Cho dev + dev lead. Mô tả 1 feature đi từ spec (SoT) → code → test → ship.
> Bộ guide liên quan: `DEV-GUIDE.md` (dev dùng SoT), `WIRING-APP-BRIEF.md` (nối SoT vào repo app).
> Repo app: `vsl-app-iip505-languoso` (iOS, Clean Architecture, Xcode + CocoaPods + FactoryKit).

---

## Quy trình 1 feature (đầu → cuối)

```
1. PM viết spec + Acceptance Criteria (AC)   → SoT: features/<x>/spec.md
2. Dev branch feat/<x> trong repo app
   → Claude Code đọc Sot/features/<x>/CLAUDE.md + Sot/contracts/ + Sot/CONVENTIONS.md
   → code sau feature flag feature.<x>
3. TEST (3 lớp — xem dưới)
4. PR trong repo app → review (người + ios-code-reviewer agent) → (CI) → merge vào build (ship dark sau flag)
5. Bật flag khi sẵn sàng → release
```

**Nguyên tắc:**
- Dev **đọc** SoT (spec/contract/convention), **không** tự bịa API/spec. Cần đổi contract → mở PR vào repo SoT (PM duyệt).
- Mỗi feature build **sau feature flag** → làm dở vẫn ship dark, `main` luôn build được.
- Feature phụ thuộc `contracts/`, **không** phụ thuộc feature khác.

---

## TEST — 3 lớp

| Lớp | Là gì | Ai/cái gì làm | Trạng thái repo app |
|---|---|---|---|
| **1. Acceptance Criteria** | "Làm đúng cái cần không" — checklist AC1..N trong spec | Dev đối chiếu từng AC; PM nghiệm thu | ✅ Dùng ngay (AC có sẵn trong SoT) |
| **2. Unit/Integration** | "Logic đúng không" — XCTest cho UseCase / Repository / ViewModel | Dev + Claude viết test | ❌ **Chưa có test target** → cần dựng |
| **3. UI / thủ công** | "Nhìn thấy chạy thật" — build lên simulator, bấm thử | Dev (Cmd+R) + skill `ios-simulator-skill` (build/screenshot/tap tự động) | ✅ Dùng ngay |
| **CI** | Tự chạy lớp 1+2 mỗi PR; đỏ thì chặn merge | GitHub Actions | ❌ **Chưa có** → cần dựng |

### AC là gì & vì sao quan trọng
Acceptance Criteria = danh sách hành vi **quan sát/test được**, PM viết **trong spec trước khi code**.
Đây là định nghĩa "xong" rõ ràng. Test (thủ công bây giờ, XCTest sau này) **map 1:1 với AC**.

---

## Hiện tại (làm được NGAY — chưa cần dựng gì)
- Dev + Claude Code code theo spec/contract từ SoT.
- **Test = checklist AC thủ công** + chạy simulator (dùng `ios-simulator-skill` chụp/tap kiểm UI) +
  **`ios-code-reviewer` agent** (repo app đã có) review code.
- PR review bằng người + agent → merge.
- ⚠️ Hạn chế: **chưa có lưới tự động** (lớp 2 + CI trống) → còn dựa kỷ luật + kiểm tay.

## Đích (sau khi dựng test target + CI — "Mức 3" trong WIRING-APP-BRIEF)
- AC trong spec → **XCTest** thật.
- Mỗi PR, **CI tự chạy** build + test + kiểm "code lệch contract không" → **đỏ thì không merge được**.
- *Code chưa pass AC ⇒ chưa xong*, máy ép tự động, không cần kiểm tay.

---

## Sơ đồ tổng
```
SoT (spec + AC + contract)  →  Dev + Claude Code  →  test (AC + XCTest + simulator)
                                                          ↓
        PR  →  review (người + ios-code-reviewer)  →  CI ✔  →  build (flag)  →  release
```

**Khác biệt cốt lõi so với trước:** "test" không còn là "ai đó bấm thử + cảm tính".
**AC viết sẵn trong spec từ trước khi code** = chuẩn "xong" rõ ràng, và (sau CI) **máy ép tự động**.

## Việc nền cần dev lead quyết
Dựng **test target (XCTest) + CI (GitHub Actions)** cho repo app — để lớp-2 và tự-động-hoá hoạt động.
Chưa dựng thì vẫn chạy được nhưng test còn thủ công. (Chi tiết: `WIRING-APP-BRIEF.md` — Mức 3.)
