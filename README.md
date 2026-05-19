# AperoServiceKitSwift

Thư viện iOS wrap **Qwen API inhouse** của Apero. Đóng gói SPM (source) hoặc XCFramework (binary closed-source).

Tên module SPM: `AperoServiceKitSwift` — `import AperoServiceKitSwift`

- **Platform:** iOS 17+, macOS 14+
- **Swift:** 5.10+, hỗ trợ Swift 6 strict concurrency
- **API style:** async/await · Combine Publisher · closure callback
- **Streaming:** SSE (Server-Sent Events) cho `chat/completions`
- **Upload:** foreground + background URLSession, retry tự động, progress callback

---

## Mục lục
1. [Kiến trúc](#1-kiến-trúc)
2. [Cài đặt](#2-cài-đặt)
3. [Khởi tạo](#3-khởi-tạo)
4. [Chat — streaming](#4-chat--streaming)
5. [Chat — non-streaming](#5-chat--non-streaming)
6. [HTTP generic (GET/POST/PUT/PATCH/DELETE)](#6-http-generic)
7. [Upload ảnh & file (foreground)](#7-upload-ảnh--file-foreground)
8. [Background upload (sống sót khi app suspended)](#8-background-upload)
9. [Retry policy](#9-retry-policy)
10. [Progress callback](#10-progress-callback)
11. [Mở rộng & test](#11-mở-rộng--test)

---

## 1. Kiến trúc

```
AperoServiceKitSwift/
├── Core/                       ← Public API
│   ├── QwenClient.swift        Entry point
│   ├── QwenConfig.swift        apiKey, appName, headers, timestamp, backgroundIdentifier
│   └── QwenError.swift         Error enum
├── Models/                     ← Public DTOs
│   ├── ChatMessage.swift
│   ├── ChatCompletion.swift
│   └── Models.swift
├── Networking/                 ← Internal
│   ├── Endpoint.swift
│   ├── HTTPClient.swift
│   ├── TimestampManager.swift
│   ├── MultipartFormData.swift   ← multipart builder
│   ├── ForegroundUploader.swift  ← delegate-based session, có progress
│   ├── BackgroundUploader.swift  ← URLSessionConfiguration.background
│   └── RetryPolicy.swift         (public) exponential backoff
└── Streaming/
    └── SSEParser.swift
```

User chỉ thấy `QwenClient`, `QwenConfig`, `QwenError`, models, `RetryPolicy`, `MultipartPart`. Mọi networking ẩn.

---

## 2. Cài đặt

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/anhnh-iOS/AperoServiceKitSwift.git", from: "1.2.0")
]

.target(
    name: "YourApp",
    dependencies: [
        .product(name: "AperoServiceKitSwift", package: "AperoServiceKitSwift")
    ]
)
```

Hoặc trong Xcode: **File → Add Package Dependencies → paste repo URL → version `1.2.0`** (Up to Next Major).

### XCFramework (binary, closed-source)

```bash
./Scripts/build-xcframework.sh
```

Output: `build/AperoServiceKitSwift.xcframework`. Reference qua `binaryTarget` trong `Package.swift`.

---

## 3. Khởi tạo

```swift
import AperoServiceKitSwift

let config = QwenConfig(
    apiKey: "sk-inhouse-xxxxx",
    appName: "MyAwesomeApp",
    baseURL: URL(string: "https://qwen.apero.vn/v1")!,
    customHeaders: [
        "X-Tenant-Id": "tenant-123"
    ],
    headerMode: .merge,                                // .merge | .customOnly
    timestampConfig: nil,                              // optional — server timestamp sync
    timeoutInterval: 60,
    streamTimeoutInterval: 300,
    backgroundSessionIdentifier: "vn.apero.MyApp.qwenkit.bg"  // BẮT BUỘC nếu dùng background upload
)

let client = QwenClient(config: config)
```

### Server timestamp sync (optional)

Nếu server yêu cầu mỗi request có header timestamp (đồng bộ với server clock):

```swift
let tsConfig = TimestampConfig(
    path: "api/timestamp",                  // GET endpoint trả {"data": {"timestamp": 1234567890}}
    headerName: "x-api-timestamp"           // header SDK sẽ inject
)
let config = QwenConfig(
    apiKey: "...",
    appName: "...",
    baseURL: ...,
    timestampConfig: tsConfig
)
```

SDK sẽ fetch timestamp background khi init, cache, và inject vào mọi request.

---

## 4. Chat — streaming

### async/await (khuyến nghị)

```swift
let request = ChatCompletionRequest(
    model: "qwen-max",
    messages: [
        .system("You are a helpful assistant."),
        .user("Giải thích quantum computing trong 3 câu.")
    ],
    temperature: 0.7,
    stream: true
)

for try await chunk in client.streamChat(request) {
    if let delta = chunk.choices.first?.delta.content {
        print(delta, terminator: "")
    }
}
```

Cancel: `task.cancel()` trên `Task` đang chạy → throws `QwenError.cancelled`.

### Combine

```swift
client.streamChatPublisher(request)
    .compactMap { $0.choices.first?.delta.content }
    .receive(on: DispatchQueue.main)
    .sink(
        receiveCompletion: { _ in },
        receiveValue: { text in self.outputView.append(text) }
    )
    .store(in: &bag)
```

### Closure (UIKit-friendly)

```swift
let streamTask = client.streamChat(
    request,
    onChunk: { chunk in
        if let text = chunk.choices.first?.delta.content {
            DispatchQueue.main.async { self.label.text? += text }
        }
    },
    onComplete: { result in
        if case .failure(let err) = result { print(err) }
    }
)
streamTask.cancel()
```

---

## 5. Chat — non-streaming

```swift
// Decode thành model
let response = try await client.chat(request)
print(response.choices.first?.message.content ?? "")

// Hoặc raw JSON
let data = try await client.chatRaw(request)
```

---

## 6. HTTP generic

Mỗi HTTP method đều có 2-3 biến thể: **decode `T`** + **raw `Data`** + (nếu có body) **`Data` body**.

### GET

```swift
// Decode
struct UserDTO: Decodable { let id: String; let name: String }
let user: UserDTO = try await client.get(path: "users/me", as: UserDTO.self)

// Raw
let data = try await client.getRaw(path: "users/me")

// List models (helper sẵn)
let models: [ModelInfo] = try await client.listModels()
```

### POST

```swift
struct CreateBody: Encodable { let title: String }

// Encodable body → decode T
let created: UserDTO = try await client.post(
    path: "users",
    body: CreateBody(title: "John"),
    as: UserDTO.self
)

// Encodable body → raw Data
let data = try await client.postRaw(path: "users", body: CreateBody(title: "John"))

// Raw Data body → decode T
let created: UserDTO = try await client.postRawData(
    path: "users",
    body: jsonData,
    as: UserDTO.self
)

// Raw Data body → raw Data
let data = try await client.postRawData(path: "users", body: jsonData)
```

### PUT / PATCH

API y hệt POST: `put(...)`, `putRaw(...)`, `putRawData(...)` và tương tự cho `patch`.

```swift
let updated: UserDTO = try await client.put(
    path: "users/123",
    body: CreateBody(title: "Renamed"),
    as: UserDTO.self
)

let patched: UserDTO = try await client.patch(
    path: "users/123",
    body: ["title": "Patched"],
    as: UserDTO.self
)
```

### DELETE

```swift
struct DeleteResult: Decodable { let deleted: Bool }

// Không body
let res: DeleteResult = try await client.delete(path: "users/123", as: DeleteResult.self)

// Với body Codable
let res: DeleteResult = try await client.delete(
    path: "users/bulk",
    body: ["ids": [1, 2, 3]],
    as: DeleteResult.self
)

// Raw
let data = try await client.deleteRaw(path: "users/123")
```

---

## 7. Upload ảnh & file (foreground)

Upload tự động kèm **retry** + **progress callback**.

### Upload ảnh

```swift
struct UploadResp: Decodable { let url: String }

let resp: UploadResp = try await client.uploadImage(
    path: "files/upload",
    imageData: image.jpegData(compressionQuality: 0.8)!,
    filename: "photo.jpg",
    extraFields: ["folder": "chat-images"],
    policy: .default,                                      // retry policy (xem mục 9)
    onProgress: { fraction in                              // [0.0, 1.0]
        Task { @MainActor in
            progressView.progress = Float(fraction)
        }
    },
    as: UploadResp.self
)
```

Raw variant: `uploadImageRaw(...)` — trả `Data`.

### Upload file từ disk

```swift
let fileURL = URL(fileURLWithPath: "/tmp/report.pdf")

let resp: UploadResp = try await client.uploadFile(
    path: "files/upload",
    fileURL: fileURL,
    onProgress: { print("\(Int($0 * 100))%") },
    as: UploadResp.self
)
```

Raw variant: `uploadFileRaw(...)`.

### Generic multipart (nhiều field)

```swift
let parts: [MultipartPart] = [
    .text(name: "model", value: "qwen-vl"),
    .text(name: "prompt", value: "Mô tả ảnh này"),
    .file(name: "image", filename: "a.png", mimeType: "image/png", data: imageData),
    .file(name: "ref",   filename: "ref.pdf", mimeType: "application/pdf", data: pdfData)
]

let resp: UploadResp = try await client.uploadMultipart(
    path: "vision/analyze",
    parts: parts,
    method: .post,                  // .post (default) | .put
    as: UploadResp.self
)
```

`MultipartPart.image(name:filename:data:mimeType:)` là helper convenience.

> **MIME type:** nếu không truyền, SDK đoán từ extension (jpg/png/heic/pdf/mp4/zip/...).

---

## 8. Background upload

Sống sót khi user khóa máy, chuyển app, hoặc app bị suspended bởi iOS.

### Setup

**Bước 1:** Truyền `backgroundSessionIdentifier` khi tạo `QwenConfig` (xem mục [3](#3-khởi-tạo)).

**Bước 2:** Wire AppDelegate (BẮT BUỘC):

```swift
// AppDelegate.swift
func application(_ application: UIApplication,
                 handleEventsForBackgroundURLSession identifier: String,
                 completionHandler: @escaping () -> Void) {
    qwenClient.handleBackgroundEvents(
        identifier: identifier,
        completionHandler: completionHandler
    )
}
```

> Nếu dùng SwiftUI `@main App`, đăng ký `UIApplicationDelegateAdaptor` cho 1 `AppDelegate` chứa method trên.

### Sử dụng

API giống foreground, chỉ thêm prefix `background`:

```swift
let resp: UploadResp = try await client.backgroundUploadImage(
    path: "files/upload",
    imageData: imageData,
    filename: "photo.jpg",
    policy: .default,
    onProgress: { fraction in /* update UI */ },
    as: UploadResp.self
)

// File từ disk
let resp: UploadResp = try await client.backgroundUploadFile(
    path: "files/upload",
    fileURL: fileURL,
    as: UploadResp.self
)

// Multipart generic
let resp: UploadResp = try await client.backgroundUploadMultipart(
    path: "vision/analyze",
    parts: parts,
    as: UploadResp.self
)
```

Tất cả đều có raw variant: `backgroundUploadImageRaw`, `backgroundUploadFileRaw`, `backgroundUploadMultipartRaw`.

### Nếu chưa cấu hình background identifier

```swift
// Throws QwenError.backgroundSessionNotConfigured
```

### Giới hạn cần biết

| Hành vi | Trạng thái |
|---|---|
| App suspended → upload tiếp tục | ✅ |
| iOS relaunch app deliver event | ✅ (qua `handleEventsForBackgroundURLSession`) |
| User force-quit app | ⚠️ Upload tiếp tục server-side nhưng continuation cũ mất — caller cần check trạng thái thủ công |
| Progress callback | ✅ Gọi qua delegate `didSendBodyData` |
| Test với mock URLProtocol | ❌ Background session không hỗ trợ URLProtocol injection |

---

## 9. Retry policy

Mọi upload (foreground + background) đều tự retry các lỗi tạm thời.

### Presets

```swift
RetryPolicy.none          // không retry — 1 lần thử duy nhất
RetryPolicy.default       // 3 retry, 1s → 2s → 4s (mặc định nếu không truyền)
RetryPolicy.aggressive    // 5 retry, 0.5s → 1s → 2s → 4s → 8s
```

### Custom

```swift
let custom = RetryPolicy(
    maxRetries: 4,
    baseDelay: 2.0,        // lần retry n: baseDelay * 2^(n-1)
    maxDelay: 60.0,        // cap delay
    jitter: 1.0            // ±1s ngẫu nhiên (tránh thundering herd)
)
```

### Quy tắc

| Loại lỗi | Retry? |
|---|---|
| `.transport` (timeout, mất mạng) | ✅ |
| `.server(5xx, _)` | ✅ |
| `.server(4xx, _)` | ❌ (lỗi logic caller) |
| `.cancelled` | ❌ |
| `.decodingFailed` / `.encodingFailed` / `.malformedStream` / `.invalidURL` | ❌ |

### Tắt retry

```swift
let resp = try await client.uploadImage(
    path: "...", imageData: data, filename: "a.jpg",
    policy: .none,
    as: UploadResp.self
)
```

---

## 10. Progress callback

```swift
onProgress: (@Sendable (Double) -> Void)?
```

- `Double` trong khoảng `[0.0, 1.0]`
- Gọi từ **background queue** — phải bridge sang main thread khi update UI:

```swift
onProgress: { fraction in
    Task { @MainActor in
        self.progressBar.setProgress(Float(fraction), animated: true)
        self.label.text = "\(Int(fraction * 100))%"
    }
}
```

- Khi **retry**, progress sẽ reset về thấp (URLSession bắt đầu lại từ đầu byte 0). UI nên hiển thị "Đang thử lại..."

---

## 11. Mở rộng & test

### Thêm endpoint mới

Method generic `get/post/put/patch/delete` đã đủ cho hầu hết nhu cầu. Nếu cần wrapper riêng:

1. Tạo Codable model trong `Models/`
2. Thêm public method trong `QwenClient.swift` gọi `http.send(...)`

### Test

```bash
swift test
```

Mock URLSession bằng `URLProtocol` để test foreground request. Background session **không** mock được — phải test trên thiết bị thật.

---

## 12. License

Internal — Apero. Closed-source khi phát hành dạng XCFramework.
