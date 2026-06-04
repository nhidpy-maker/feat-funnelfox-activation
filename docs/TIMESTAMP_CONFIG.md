# Cấu hình `timestampConfig`

Hướng dẫn cấu hình `TimestampConfig` cho app sau khi SDK chuyển sang cơ chế **offset** (giờ server tươi cho mỗi request).

## TL;DR — config hiện tại của bạn KHÔNG cần đổi

```swift
let config = ApeConfig(
    appName: Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
    baseURL: baseURL,
    bundleId: Bundle.main.bundleIdentifier,
    apiKey: apiKey,
    timestampConfig: TimestampConfig(path: timestampPath),   // ✅ giữ nguyên
    tokenStore: tokenStore,
    tokenRefresher: makeTokenRefresher(tokenStore: tokenStore, apiKey: apiKey),
    signingConfig: SigningConfig(publicKeyPEM: publicKeyPEM, nonceProvider: nil)
)
```

`TimestampConfig(path: timestampPath)` vẫn hợp lệ y như cũ. SDK sẽ:
1. Lúc init: gọi `GET {baseURL}/{timestampPath}` **một lần** (background) để sync.
2. Tính `offset = giờ_server − giờ_máy`.
3. Mỗi request lấy `giờ_máy_hiện_tại + offset` → luôn khớp giờ server, **không gọi lại endpoint**.

> Thay đổi nằm hoàn toàn bên trong SDK. Bạn chỉ cần đổi config khi muốn dùng **endpoint timestamp ở host khác** `baseURL` (xem bên dưới).

---

## Khi nào cần đổi: endpoint timestamp khác host với `baseURL`

Trước đây timestamp luôn ghép vào `baseURL` (`baseURL + path`). Giờ `TimestampConfig` có thêm field `url` để truyền **full URL verbatim** — bỏ qua `baseURL`.

| Tình huống | Cách cấu hình |
|---|---|
| Timestamp cùng host với API (mặc định) | `TimestampConfig(path: "api/timestamp")` |
| Timestamp ở **host/base khác** | `TimestampConfig(url: URL(string: "https://other-host/ts")!)` |

```swift
// Endpoint timestamp nằm ở domain riêng:
timestampConfig: TimestampConfig(
    url: URL(string: "https://clock.apero.vn/api/timestamp")!
)
```

**Precedence**: nếu set `url` thì `url` được dùng nguyên văn, `path` bị bỏ qua. Không set `url` → fallback `baseURL + path` như cũ.

---

## Tham số đầy đủ của `TimestampConfig`

```swift
TimestampConfig(
    path: String = "",                  // relative so với baseURL; bỏ qua nếu có `url`
    url: URL? = nil,                    // full URL endpoint timestamp (override baseURL+path)
    headerName: String = "x-api-timestamp",  // tên header inject timestamp
    parser: @Sendable (Data) throws -> Int = .defaultParser  // parse response → epoch ms
)
```

- `headerName`: đổi nếu server đọc timestamp từ header tên khác.
- `parser`: mặc định parse schema `{ "data": { "timestamp": <ms> } }`. Tự cung cấp nếu response có schema khác.

---

## Re-sync offset (khuyến nghị)

Offset được sync tự động ở 3 mốc — **không cần code thêm**:

| Mốc | Cơ chế |
|---|---|
| Cold-start (app khởi động) | SDK tự prewarm lúc `ApeClient` init |
| Dính `ERR05` (signature expired) | SDK tự `refresh()` + retry 1 lần |
| App từ background về foreground | **Bạn nên** gọi `await client.refreshTimestamp()` |

Mục đích re-sync khi về foreground: phòng trường hợp người dùng chỉnh giờ máy lúc app ở background, hoặc treo máy lâu khiến offset cũ. Ví dụ:

```swift
// SwiftUI
.onChange(of: scenePhase) { phase in
    if phase == .active {
        Task { await client.refreshTimestamp() }
    }
}

// hoặc UIKit
func sceneWillEnterForeground(_ scene: UIScene) {
    Task { await client.refreshTimestamp() }
}
```

> Đây là tùy chọn "nên có", không bắt buộc — nếu bỏ qua, cơ chế `ERR05` retry vẫn tự sửa khi server từ chối signature.

---

## Lưu ý về fallback

Nếu **lần sync đầu thất bại** (vd mất mạng lúc cold-start), offset chưa có → tạm dùng giờ máy thuần cho request đầu. Server có thể trả `ERR05` → SDK tự refresh offset rồi retry. Đây là hành vi self-correct, không cần xử lý ở app.
