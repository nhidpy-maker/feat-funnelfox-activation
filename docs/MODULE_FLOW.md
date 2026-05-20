# AperoServiceKitSwift — Luồng hoạt động khi app gọi module để call API

Tài liệu này mô tả **bên trong** module hoạt động ra sao khi app host gọi một method bất kỳ trên `ApeClient` (auth/learning/upload) để thực hiện một HTTP request (JSON, streaming SSE, presigned PUT, multipart upload, hoặc background upload).

- Request đi qua những lớp nào.
- Header (timestamp / token / signature / bundleId / appName) được áp ở bước nào, theo thứ tự override ra sao.
- Token refresh tự động hoạt động thế nào.
- SSE event-typed parse như thế nào.
- Lỗi từ đâu và mang nghĩa gì.

> Code comment trong source dùng tiếng Việt — tài liệu này giữ cùng phong cách.

---

## 1. Tổng quan kiến trúc

```
┌─────────────────────────────────────────────────────────────┐
│  App host (iOS / macOS)                                     │
│  - Tạo ApeConfig                                            │
│  - Tạo ApeClient(config:)                                   │
│  - Gọi client.auth.*  / client.learning.*  / client.upload.*│
└──────────────────────────┬──────────────────────────────────┘
                           │ public API
                           ▼
┌─────────────────────────────────────────────────────────────┐
│  Core/ApeClient + AuthService + LearningService             │
│       + UploadService                       (public)        │
│  - Thin facade: build Endpoint + DTO                        │
│  - Đẩy xuống HTTPClient                                     │
└──────────────────────────┬──────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│  Networking/HTTPClient                      (internal)      │
│  - Single source of truth cho mọi request                   │
│  - Snapshot accessToken + timestamp                         │
│  - Build URLRequest qua Endpoint.makeRequest                │
│  - Validate response: 2xx | api(errorCode) | unauthorized   │
│  - Bao withAuth401Retry (refresh-on-ERR108)                 │
│  - Bao withRetry (transport + 5xx) cho upload               │
└──────┬──────────────┬─────────────────┬─────────────┬───────┘
       │              │                 │             │
       ▼              ▼                 ▼             ▼
  URLSession   LearningSSEParser  ForegroundUploader  putAbsolute
   .data /     (Streaming/)        + BackgroundUploader  (presigned PUT)
   .bytes                            (Networking/)
```

Public surface chỉ nằm trong `Core/` và `Models/`. `Networking/` + `Streaming/` đều internal — app host không bao giờ tự build `URLRequest`. Quy tắc bất biến: mọi đường ra mạng (trừ presigned PUT) đều đi qua `HTTPClient.buildRequest` → `Endpoint.makeRequest` → `ApeConfig.buildHeaders`.

Presigned PUT (`HTTPClient.putAbsolute`) là ngoại lệ duy nhất — bypass `buildHeaders` vì URL đã ký sẵn, không cần Authorization/App-name từ SDK.

---

## 2. Vòng đời: từ `ApeConfig` đến request đầu tiên

### 2.1. App tạo config

```swift
let config = ApeConfig(
    appName: "MyApp",
    baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!,
    bundleId: "vn.apero.MyApp",
    timestampConfig: TimestampConfig(path: "api/timestamp"),
    backgroundSessionIdentifier: "vn.apero.MyApp.apekit.bg",
    tokenStore: TokenStore(),
    tokenRefresher: { refresh in
        return (accessToken: "new", refreshToken: "newRefresh")
    },
    signatureProvider: { method, path, body, ts in "your-signature" }
)
```

| Field | Tác dụng |
|---|---|
| `appName` + `appNameHeaderKey` | Nạp `App-name` (default key) — đổi key nếu backend yêu cầu khác. |
| `bundleId` | Nạp `x-api-bundleid`. |
| `baseURL` | Tiền tố cho mọi `Endpoint.path` (trừ presigned PUT). |
| `customHeaders` + `headerMode` | `.merge` (mặc định, override default) hoặc `.customOnly` (full control). |
| `timestampConfig` | Bật fetch + cache timestamp, inject `x-api-timestamp`. |
| `tokenStore` | Actor lưu access/refresh token in-memory. SDK đọc snapshot mỗi request. |
| `tokenRefresher` | Closure refresh — gọi khi `ERR108`. App tự implement. |
| `signatureProvider` | Closure build `x-api-signature`. App tự cung cấp scheme. |
| `sessionConfiguration` | Cho phép inject `URLProtocol` test mock. |
| `backgroundSessionIdentifier` | Bật background upload (Apple yêu cầu unique). |

### 2.2. App tạo `ApeClient`

```swift
let client = ApeClient(config: config)
```

Internal:
1. `HTTPClient(config:)` được tạo:
   - `URLSession` thường (từ `config.sessionConfiguration`).
   - `ForegroundUploader` (delegate-based session).
   - `TimestampManager` (chỉ khi `timestampConfig != nil`).
   - `BackgroundUploader` (chỉ khi `backgroundSessionIdentifier != nil`).
2. `AuthService`, `LearningService`, `UploadService` được khởi tạo, share cùng `HTTPClient`.
3. Nếu có `timestampConfig`, `Task.detached` gọi `prewarmIfNeeded()` (fetch + cache timestamp). Fire-and-forget.

---

## 3. Luồng request chuẩn (non-streaming JSON, có envelope)

Lấy ví dụ `client.learning.listLessons()` — đại diện cho mọi endpoint có response envelope chuẩn.

```
client.learning.listLessons()
   │
   ▼
LearningService.listLessons:
   - Endpoint(path: "learning/lessons", method: .get)
   - http.sendUnwrapped(endpoint, decode: [Lesson].self)
   │
   ▼
HTTPClient.sendUnwrapped<T>:
   └─► withAuth401Retry(operation:)              ← Bao 1 lần retry trên ERR108
         └─► sendUnwrappedNoAuthRetry:
               └─► sendRawDecoded → ApeEnvelope<T>.data → T

HTTPClient.sendRawDecoded:
   1. buildRequest:
        - timestamp = await timestampManager?.currentTimestamp()
        - accessToken = await config.tokenStore.accessToken
        - Endpoint.makeRequest(config, streaming: false, timestamp, accessToken)
            │
            ▼
        ApeConfig.buildHeaders(method, path, body, extra, timestamp, accessToken):
            1. Content-Type: application/json + Accept: application/json
            2. {appNameHeaderKey}: appName (e.g. "App-name": "MyApp")
            3. x-api-bundleid: bundleId  (nếu set)
            4. Authorization: Bearer accessToken  (nếu accessToken != nil)
            5. Merge customHeaders                (override 1-4)
            6. Inject x-api-timestamp             (nếu chưa set)
            7. Inject x-api-signature             (nếu signatureProvider set + chưa set)
            8. Apply extra (per-request)          (override toàn bộ)
   2. URLSession.data(for: request)
   3. HTTPClient.validate(response, data)
        - 2xx → ok
        - non-2xx + decode được ApeErrorEnvelope:
            • errorCode ∈ {ERR15, ERR109} → ApeError.unauthorized
            • else → ApeError.api(statusCode, errorCode, message, correlationId)
        - non-2xx + không decode được → ApeError.server(statusCode, body)
   4. JSONDecoder.decode(ApeEnvelope<[Lesson]>.self)
   5. envelope.data → [Lesson]
```

### 3.1. Quy tắc precedence cho header

`ApeConfig.buildHeaders` áp dụng theo thứ tự sau (nhánh `.merge`):

1. **Base**: Content-Type, Accept, App-name, optional x-api-bundleid, optional Authorization.
2. **Merge `customHeaders`** (per-config override).
3. **Inject timestamp** vào `timestampConfig.headerName` nếu caller chưa tự set.
4. **Inject signature** vào `x-api-signature` qua `signatureProvider(method, path, body, timestamp)` nếu chưa set.
5. **`extra` (per-request)** override toàn bộ.

Khi `streaming == true`, `Endpoint.makeRequest` set cứng `Accept = text/event-stream` *sau* bước 5.

### 3.2. Khi nào dùng `sendUnwrapped` vs `sendRaw` vs `send`

| Method | Khi dùng |
|---|---|
| `sendUnwrapped<T>(_, decode:)` | Endpoint trả `{statusCode, data: T}` chuẩn → SDK unwrap, trả `T`. |
| `send<T>(_, decode:)` | Endpoint trả raw `T` (không có envelope). Hiếm dùng. |
| `sendRaw(_)` | Endpoint trả body bất kỳ — caller tự xử lý. Dùng cho `data: null` (onboarding/logout) hoặc raw stream. |
| `sendUnwrappedNoAuthRetry` | **Internal** — chỉ `AuthService.login/refresh` dùng, tránh recursion với `tokenRefresher`. |

---

## 4. Auth-retry hook (refresh-on-401)

`HTTPClient.withAuth401Retry` bao quanh `send` / `sendRaw` / `sendUnwrapped` / `foregroundUpload` / `bytes(for:)`:

```
withAuth401Retry { operation() }
   │
   ├── operation() ─ success → return
   │
   └── operation() ─ throws ApeError.api(401, "ERR108", ...) AND
         config.tokenRefresher != nil AND
         tokenStore.refreshToken != nil:
       1. let new = try await tokenRefresher(currentRefresh)
       2. await tokenStore.update(access, refresh)
       3. operation() lần 2 (build request mới, có token mới)
       4. return kết quả lần 2 (hoặc throw nếu vẫn fail)
```

**Không retry** trong các trường hợp:
- `ERR15` / `ERR109` → `.unauthorized` ngay (caller clear token + redirect login).
- `ERR108` nhưng `tokenRefresher == nil` → bubble `.api(401, "ERR108", ...)`.
- `ERR108` nhưng `tokenStore.refreshToken == nil` → bubble.
- Refresher closure throw → bubble lỗi gốc của closure.

**Tránh recursion**: nếu `tokenRefresher` closure gọi `client.auth.refresh()` thì refresh sẽ lại bị wrap → vòng. Vì vậy `AuthService.login` và `AuthService.refresh` dùng `sendUnwrappedNoAuthRetry` để skip wrap. App khi cấu hình closure nên gọi URLSession trực tiếp (xem `docs/APERO_USAGE.md`) thay vì gọi lại SDK.

---

## 5. Luồng streaming (SSE) — Learning session

```
client.learning.streamSession(conversationId:, turn:)
   │
   ▼
LearningService.streamSession (async/throws Stream):
   - Endpoint(path: "learning/session/<id>", method: .post, body: turn)
   - http.bytes(for: endpoint)
        └─► withAuth401Retry { ... }
              └─► URLSession.bytes(for: request)
              └─► validate(response, nil)
   - LearningSSEParser.events(from: bytes)
   - yield event vào AsyncThrowingStream
```

`LearningSSEParser`:
- Loop `bytes.lines`, đọc dòng `data:`.
- Decode JSON, đọc field `type` discriminator.
- Switch theo `type`:
  - `stream_chunk` → `.streamChunk(content:)`
  - `lesson_turn` → `.lessonTurn(LessonTurnPayload)`
  - `tts_ready` → `.ttsReady(audioUrl:)`
  - `tts_error` / `tts_timeout` → `.ttsError`/`.ttsTimeout`
  - `stream_end` → `.streamEnd(text:, audioUrl:, isFinished:, selectedQuizIds:)`
  - `error` → `.error(message:)`
  - **default** → skip (forward-compat — server thêm event mới).

`auth-retry` chỉ áp cho phase trước khi byte đầu tiên về. Sau khi stream mở, không retry — caller tự handle.

3 biến thể public:
- `streamSession(conversationId:, turn:)` → `AsyncThrowingStream<LearningStreamEvent, Error>`.
- `streamSession(..., onEvent:, onComplete:)` → `StreamTask` để cancel (UIKit-friendly).
- `streamSessionPublisher(...)` → Combine `AnyPublisher` (cancel subscription = cancel stream).

---

## 6. Presigned PUT upload

```
client.upload.uploadAudio(data:, fileName:, contentType:)
   │
   ▼
UploadService.uploadAudio:
   1. presigned = try await presignedURL(fileName:, contentType:, size:)
        │
        ▼ (qua sendUnwrapped — endpoint chuẩn có envelope)
        GET /upload/presigned-url?... → PresignedURLResponse {url, key, expiresIn}
   2. http.putAbsolute(url: presigned.url, body: data, contentType:, onProgress:)
        │
        ▼ (BYPASS Endpoint.makeRequest + buildHeaders)
        URLRequest(url: presigned.url)
        urlReq.httpMethod = "PUT"
        urlReq.setValue(contentType, forHTTPHeaderField: "Content-Type")
        foregroundUploader.upload(request:, body:, onProgress:)
            - Ghi body ra tmp/, uploadTask(with:fromFile:)
            - Delegate didSendBodyData → onProgress(fraction)
            - Delegate didCompleteWithError → resume continuation
   3. return presigned.key
```

`putAbsolute` cố tình bỏ Authorization/App-name/timestamp/signature header — presigned URL đã ký sẵn auth trong query string, server S3 không hiểu các header SDK.

**Limit:**
- Presigned URL `expiresIn` ~ 3600s. Nếu upload chậm hơn → S3 trả 403.
- Không tự retry — URL khác mới. Caller tự handle.
- Background presigned PUT chưa support (Phase 7 chỉ làm foreground).

---

## 7. Multipart upload (giữ lại cho endpoint khác)

`MultipartFormData` + `ForegroundUploader`/`BackgroundUploader` vẫn nguyên (generic). Hiện tại Apero learning API không yêu cầu, nhưng giữ lại để mở rộng. Pattern: build `MultipartPart` → `MultipartFormData.build(parts:)` → `Endpoint` với `Content-Type` đã có boundary → `http.foregroundUpload(...)` hoặc `http.backgroundUpload(...)`.

---

## 8. Retry — `RetryPolicy.shouldRetry`

`HTTPClient.withRetry` bao quanh **chỉ** upload (foreground + background). Request thường (`send/sendRaw/sendUnwrapped/bytes`) **không retry tự động** — riêng `withAuth401Retry` là vòng retry duy nhất cho 401-ERR108.

| Error | Retry? |
|---|---|
| `.transport(...)` | ✅ |
| `.server(5xx, ...)` | ✅ |
| `.api(5xx, ...)` | ✅ |
| `.server(4xx, ...)` / `.api(4xx, ...)` | ❌ |
| `.unauthorized(...)` | ❌ |
| `.cancelled`, `.decodingFailed`, `.encodingFailed`, `.malformedStream`, `.invalidURL`, `.backgroundSessionNotConfigured` | ❌ |
| Lỗi không phải `ApeError` | ✅ (transient assumption) |

Default policy: 3 retries, exponential `1s → 2s → 4s`, cap `30s`, jitter `[0, 0.5]s`.

---

## 9. Timestamp sync

`TimestampManager` actor:

```
ApeClient.init
   └─ Task.detached → http.prewarmIfNeeded()
                         └─ timestampManager.prewarm()
                               └─ refresh()   ← chỉ 1 lần (hasPrewarmed)

Mỗi request:
   └─ HTTPClient.buildRequest
        └─ timestamp = await timestampManager?.currentTimestamp()
                          └─ cachedTimestamp ?? Date().timeIntervalSince1970 * 1000

Caller chủ động:
   - await client.refreshTimestamp()  → fetch mới ngay
   - await client.currentTimestamp()  → đọc cache (debug)
```

Khi nào nên `refreshTimestamp`: sau khi app từ background về foreground; trước chuỗi request nhạy cảm thời gian.

---

## 10. Error mapping

| Case | Khi nào | Recovery |
|---|---|---|
| `.invalidURL` | URL build từ config sai. | Bug — sửa config. |
| `.encodingFailed(underlying:)` | JSON / file read fail. | Log payload. |
| `.decodingFailed(underlying:)` | Response không match schema. | Backend breaking change? |
| `.transport(underlying:)` | Timeout, mất mạng. | Retry (upload tự retry). |
| `.server(statusCode:, body:)` | Non-2xx không có error envelope. | HTML page / 5xx generic. |
| `.api(statusCode:, errorCode:, message:, correlationId:)` | Non-2xx có `errorCode` chuẩn. | Match `errorCode` (ERR16 / ERR107 / ERR18 / ...). |
| `.unauthorized(errorCode:)` | `ERR15` / `ERR109`. | Clear token + redirect login. |
| `.malformedStream(reason:)` | SSE hỏng. | Log + đóng stream. |
| `.cancelled` | Caller hủy. | User action — không show. |
| `.backgroundSessionNotConfigured` | Gọi `backgroundUpload*` thiếu config. | Set `backgroundSessionIdentifier`. |
| `.unknown(message:)` | Ngoài luồng. | Log + investigate. |

`ApeErrorCode` enum public — tham chiếu các code chuẩn để switch.

---

## 11. Mở rộng — thêm endpoint mới

1. Định nghĩa request/response Codable trong `Models/<Domain>/`.
2. Trong service tương ứng (`AuthService` / `LearningService` / `UploadService`), build:
   ```swift
   let body = try JSONEncoder().encode(req)
   let endpoint = Endpoint(path: "your/path", method: .post, body: body)
   return try await http.sendUnwrapped(endpoint, decode: Response.self)
   ```
3. Stream endpoint mới → reuse `LearningSSEParser` pattern, hoặc viết parser riêng dùng `http.bytes(for:)`.
4. Upload mới → multipart (`http.foregroundUpload`) hoặc presigned (`http.putAbsolute`).

**Không** tự build `URLRequest`. **Không** tự gọi `URLSession.shared`. Mọi endpoint mới tự động có: header merge, timestamp inject, signature inject, Bearer token, validation status code, auth-retry, error mapping.

---

## 12. Checklist tích hợp cho app host

- [ ] Tạo `ApeConfig` với `appName` + `baseURL` (bắt buộc), `bundleId` (khuyến nghị).
- [ ] Đặt `appNameHeaderKey` nếu backend dùng key khác `App-name`.
- [ ] Nếu API cần timestamp đồng bộ → cung cấp `TimestampConfig`.
- [ ] Provide `tokenRefresher` closure — gọi URLSession trực tiếp, không gọi lại `client.auth.refresh()`.
- [ ] Provide `signatureProvider` khi backend bật `SIGNATURE_REQUIRED=true`.
- [ ] Persist `(accessToken, refreshToken)` qua Keychain, inject lại `tokenStore.update(...)` khi app start.
- [ ] Nếu cần background upload → set `backgroundSessionIdentifier` **và** wire AppDelegate hook (`apeClient.handleBackgroundEvents(...)`).
- [ ] Catch `ApeError.unauthorized` → clear token + navigate login.
- [ ] Catch `ApeError.api` → match `errorCode` cho UI cụ thể.
- [ ] Với SSE: cancel `Task` khi view destroy; UI update phải `@MainActor`.
- [ ] Với presigned upload: handle 403 (URL hết hạn) bằng cách gọi lại flow.
