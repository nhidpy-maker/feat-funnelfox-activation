# Mobile Migration — `createConversation` v1 → v2

> **Audience**: iOS app teams đang tích hợp `AperoServiceKitSwift`.
> **Status**: Backward-compatible — code v1 vẫn build và chạy nguyên. Chỉ **cần đụng** khi muốn dùng Explore flow hoặc set custom title.
> **Endpoint không đổi**: `POST /v1/learning/conversations` (HTTP 201).

---

## 1. TL;DR — Có gì mới

1. Thêm 2 param **optional với default**: `source: ConversationSource? = nil`, `title: String? = nil`.
2. `CreateConversationRequest` chuyển sang **`Encodable`-only** + custom `encode(to:)` dùng `encodeIfPresent` — field `nil` bị **omit** khỏi body, không gửi `"source": null`.
3. Bắt buộc set `source: .explore` khi tạo conversation từ tab Explore (xem `MOBILE_API_INTEGRATION_v2.md` §11). Để `nil` → server hiểu là LP.

Code cũ chỉ truyền `lessonId` vẫn chạy y hệt — không cần đổi gì.

---

## 2. Signature change

```diff
-public func createConversation(lessonId: String) async throws -> CreateConversationResponse
+public func createConversation(
+    lessonId: String,
+    source: ConversationSource? = nil,
+    title: String? = nil
+) async throws -> CreateConversationResponse
```

`ConversationSource` enum (đã có sẵn trong `Models/Learning/Session.swift`):

```swift
public enum ConversationSource: String, Codable, Sendable {
    case lp = "LP"
    case explore = "EXPLORE"
}
```

---

## 3. Usage patterns

### 3a. LP (không đổi)

```swift
let conv = try await client.learning.createConversation(lessonId: lesson.id)
// body gửi đi: { "lessonId": "..." } — `source` và `title` bị omit
```

### 3b. Explore (NEW — bắt buộc)

```swift
let conv = try await client.learning.createConversation(
    lessonId: exploreLesson.lessonId,
    source: .explore
)
// body: { "lessonId": "...", "source": "EXPLORE" }
```

Thiếu `source: .explore` → backend sẽ xử lý như LP và **không** upsert `ExploreCompletion` khi finalize → progress % tab Explore bị thiếu.

### 3c. Custom title (optional)

```swift
let conv = try await client.learning.createConversation(
    lessonId: lesson.id,
    source: .explore,
    title: "Practice HR phone screen — round 2"
)
// body: { "lessonId": "...", "source": "EXPLORE", "title": "..." }
```

`title == nil` → server auto-generate (lấy từ `lesson.scenarioTitle`).

---

## 4. Body encoding contract

`CreateConversationRequest.encode(to:)` dùng `encodeIfPresent` cho cả 3 field — không bao giờ emit `null`:

| `source` | `title` | Body gửi |
|---|---|---|
| `nil` | `nil` | `{"lessonId":"..."}` |
| `.lp` | `nil` | `{"lessonId":"...","source":"LP"}` |
| `.explore` | `nil` | `{"lessonId":"...","source":"EXPLORE"}` |
| `.explore` | `"foo"` | `{"lessonId":"...","source":"EXPLORE","title":"foo"}` |

Test reference: `ServiceTests.testCreateConversationReturnsExtendedResponse` (default — không truyền `source`/`title`) + `ServiceTests.testCreateConversationWithExploreSourceEncodesSourceField` (Explore + assert `title` bị omit).

---

## 5. Không có breaking change

- Không đổi tên hàm.
- Không đổi return type.
- Không bỏ param cũ.
- Field nil bị omit → backend đang nhận `{"lessonId":"..."}` từ v1 app vẫn parse bình thường.

App đang ship v1 **không cần** rebuild để fix bug. Chỉ rebuild khi muốn dùng Explore.
