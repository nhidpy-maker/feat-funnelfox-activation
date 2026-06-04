import Foundation

/// Quyết định cách build header cuối cùng cho mỗi request.
public enum HeaderMode: Sendable {
    /// (Mặc định) Merge default header SDK (`Content-Type`, `Accept`, `App-name`,
    /// `x-api-bundleid`, `x-api-key`, `Authorization`, `x-api-signature`) với `customHeaders`.
    /// `customHeaders` override default nếu trùng tên. Các header
    /// `App-name` / `x-api-bundleid` / `x-api-key` chỉ inject khi giá trị tương ứng != nil.
    case merge

    /// CHỈ dùng `customHeaders` — bỏ toàn bộ default của SDK.
    /// Dùng khi caller muốn full control (vd: app đã có header signature riêng,
    /// hoặc không cần Authorization Bearer).
    case customOnly
}

/// Kết quả của closure refresh token mà app host cung cấp.
public typealias RefreshedTokens = (accessToken: String, refreshToken: String)

/// Closure refresh token. SDK gọi closure này khi nhận `ERR108` (access expired).
/// App tự implement (gọi `/auth/refresh` hoặc cơ chế tương đương) và trả token mới.
public typealias TokenRefresher = @Sendable (_ refreshToken: String) async throws -> RefreshedTokens

/// Closure build chữ ký `x-api-signature`. App host tự cung cấp scheme.
/// Tham số: HTTP method, path (relative so với `baseURL`), body (nếu có), timestamp (ms).
///
/// Đây là cơ chế "advanced" — phần lớn caller chỉ cần dùng `SigningConfig` để SDK
/// tự build qua `SignatureBuilder.rsaPKCS1(...)`. `SignatureProvider` chỉ dùng khi
/// caller có scheme đặc thù khác RSA-PKCS1 (vd HMAC, ECDSA, ...).
public typealias SignatureProvider = @Sendable (_ method: String, _ path: String, _ body: Data?, _ timestamp: Int) -> String

/// Closure sinh nonce ngẫu nhiên (15–30 ký tự alphanumeric).
/// Mặc định: `SignatureBuilder.defaultNonce()` (24 ký tự).
public typealias NonceProvider = @Sendable () -> String

/// Cấu hình chữ ký RSA-PKCS1 cho header `x-api-signature` (spec §9).
///
/// Khi `SigningConfig` được set + `ApeConfig.apiKey` != nil, SDK tự build chữ ký
/// cho mỗi request qua `SignatureBuilder.rsaPKCS1(...)`. Không cần caller cung cấp
/// `signatureProvider` closure.
///
/// Precedence khi cả hai cùng set:
/// 1. Caller set sẵn header `x-api-signature` qua `extra` → giữ nguyên.
/// 2. `signingConfig` ưu tiên trước.
/// 3. Fallback `signatureProvider` (closure cũ).
public struct SigningConfig: Sendable {

    /// RSA public key PEM. Có/không header `-----BEGIN PUBLIC KEY-----` đều OK.
    public let publicKeyPEM: String

    /// Closure sinh nonce. Nil → payload format không kèm nonce (`"{ts}@@@{apiKey}"`).
    /// Có giá trị → payload `"{ts}@@@{apiKey}@@@{nonce}"`.
    public let nonceProvider: NonceProvider?

    public init(
        publicKeyPEM: String,
        nonceProvider: NonceProvider? = { SignatureBuilder.defaultNonce() }
    ) {
        self.publicKeyPEM = publicKeyPEM
        self.nonceProvider = nonceProvider
    }
}

/// Cấu hình endpoint timestamp.
/// SDK sẽ tự fetch + cache timestamp khi `ApeClient` init nếu config này được set.
public struct TimestampConfig: Sendable {

    /// Path relative so với `baseURL` (vd: "api/timestamp").
    /// Bỏ qua nếu `url` được set.
    public let path: String

    /// Full URL endpoint timestamp. Nếu set, SDK dùng **verbatim** — bỏ qua
    /// `baseURL` + `path`. Dùng khi endpoint timestamp nằm ở host/base khác
    /// với các API còn lại.
    ///
    /// Precedence: `url` > (`baseURL` + `path`).
    public let url: URL?

    /// Tên header sẽ inject timestamp (mặc định `x-api-timestamp`).
    public let headerName: String

    /// Closure parse response Data → Int (epoch ms hoặc s tùy server).
    /// Default parser handle schema `{data: {timestamp: Int}}` của Notica.
    public let parser: @Sendable (Data) throws -> Int

    public init(
        path: String = "",
        url: URL? = nil,
        headerName: String = "x-api-timestamp",
        parser: @escaping @Sendable (Data) throws -> Int = TimestampConfig.defaultParser
    ) {
        self.path = path
        self.url = url
        self.headerName = headerName
        self.parser = parser
    }

    /// Parser mặc định cho schema `{data: {timestamp: Int}}`.
    public static let defaultParser: @Sendable (Data) throws -> Int = { data in
        struct Wrapper: Decodable {
            struct Inner: Decodable { let timestamp: Int? }
            let data: Inner?
        }
        let decoded = try JSONDecoder().decode(Wrapper.self, from: data)
        guard let ts = decoded.data?.timestamp else {
            throw ApeError.decodingFailed(
                underlying: NSError(
                    domain: "ApeKit.Timestamp",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Missing data.timestamp in response"]
                )
            )
        }
        return ts
    }
}

/// Configuration for `ApeClient`.
///
/// Tạo một `ApeConfig` rồi truyền vào `ApeClient(config:)` để khởi tạo SDK.
public struct ApeConfig: @unchecked Sendable {

    /// Tên app gọi SDK (được nạp vào header `appNameHeaderKey` nếu `headerMode == .merge`).
    /// Nil → SDK không inject header `App-name`.
    public let appName: String?

    /// Tên header chứa `appName`. Mặc định `App-name` theo spec Apero learning API.
    /// Cho phép custom để hỗ trợ caller dùng key khác (vd `X-App-Name`).
    public let appNameHeaderKey: String

    /// Bundle ID của app — sẽ được nạp vào header `x-api-bundleid` (nếu `headerMode == .merge`).
    public let bundleId: String?

    /// API key — sẽ được nạp vào header `x-api-key` (nếu `headerMode == .merge`).
    /// Nil → SDK không inject header `x-api-key`.
    public let apiKey: String?

    /// Base URL của inhouse endpoint.
    public let baseURL: URL

    /// Custom headers bổ sung.
    /// - `.merge`: override default headers
    /// - `.customOnly`: là toàn bộ headers
    public let customHeaders: [String: String]

    /// Cách build header cho mỗi request. Mặc định `.merge`.
    public let headerMode: HeaderMode

    /// Cấu hình endpoint timestamp. Nếu set, SDK sẽ:
    /// 1. Fetch timestamp 1 lần khi `ApeClient` được tạo (background).
    /// 2. Cache lại, dùng cho mọi request sau.
    /// 3. Fallback `Date().timeIntervalSince1970 * 1000` nếu fetch fail.
    /// 4. Tự inject header `timestampConfig.headerName` vào mỗi request.
    public let timestampConfig: TimestampConfig?

    /// Timeout cho request thường (giây). Mặc định 60s.
    public let timeoutInterval: TimeInterval

    /// Timeout cho streaming request (giây). Mặc định 300s.
    public let streamTimeoutInterval: TimeInterval

    /// URLSession config (cho test/proxy injection).
    public let sessionConfiguration: URLSessionConfiguration

    /// Identifier cho background `URLSession` (dùng cho `backgroundUpload*`).
    /// Nếu nil → SDK không khởi tạo background session, gọi `backgroundUpload*` sẽ throw
    /// `.backgroundSessionNotConfigured`.
    ///
    /// Apple yêu cầu identifier **unique per app**. Vd: `"vn.apero.MyApp.apekit.bg"`.
    public let backgroundSessionIdentifier: String?

    /// Token store (luôn có, có thể tạo rỗng). SDK đọc `accessToken` để build header
    /// `Authorization: Bearer ...`. App tự persist + inject lại qua `update(...)`.
    public let tokenStore: TokenStore

    /// Closure refresh token. Khi SDK nhận `ERR108`, sẽ gọi closure này với
    /// `refreshToken` hiện tại, lưu token mới vào `tokenStore` rồi retry 1 lần.
    /// Nil → không tự retry; bubble `.api(401, "ERR108", ...)` cho caller.
    public let tokenRefresher: TokenRefresher?

    /// Closure build chữ ký `x-api-signature`. Nil → không inject signature.
    /// Chỉ dùng khi caller có scheme custom; cách khuyến nghị là `signingConfig`.
    public let signatureProvider: SignatureProvider?

    /// Cấu hình chữ ký RSA-PKCS1 built-in. Set để SDK tự build `x-api-signature`.
    /// Yêu cầu `apiKey != nil`. Có precedence cao hơn `signatureProvider`.
    public let signingConfig: SigningConfig?

    /// Bật/tắt network logging (in request/response qua `os.Logger`,
    /// subsystem `vn.apero.AperoServiceKit`).
    /// - `nil` (mặc định) → tự bật ở build DEBUG, tắt ở RELEASE.
    /// - `true` / `false` → ép bật/tắt bất kể build configuration.
    /// Các header nhạy cảm (`Authorization`, `x-api-key`, `x-api-signature`) luôn được redact.
    public let isNetworkLoggingEnabled: Bool?

    public init(
        appName: String? = nil,
        baseURL: URL,
        appNameHeaderKey: String = "App-name",
        bundleId: String? = nil,
        apiKey: String? = nil,
        customHeaders: [String: String] = [:],
        headerMode: HeaderMode = .merge,
        timestampConfig: TimestampConfig? = nil,
        timeoutInterval: TimeInterval = 60,
        streamTimeoutInterval: TimeInterval = 300,
        sessionConfiguration: URLSessionConfiguration = .default,
        backgroundSessionIdentifier: String? = nil,
        tokenStore: TokenStore = TokenStore(),
        tokenRefresher: TokenRefresher? = nil,
        signatureProvider: SignatureProvider? = nil,
        signingConfig: SigningConfig? = nil,
        isNetworkLoggingEnabled: Bool? = nil
    ) {
        self.appName = appName
        self.appNameHeaderKey = appNameHeaderKey
        self.bundleId = bundleId
        self.apiKey = apiKey
        self.baseURL = baseURL
        self.customHeaders = customHeaders
        self.headerMode = headerMode
        self.timestampConfig = timestampConfig
        self.timeoutInterval = timeoutInterval
        self.streamTimeoutInterval = streamTimeoutInterval
        self.sessionConfiguration = sessionConfiguration
        self.backgroundSessionIdentifier = backgroundSessionIdentifier
        self.tokenStore = tokenStore
        self.tokenRefresher = tokenRefresher
        self.signatureProvider = signatureProvider
        self.signingConfig = signingConfig
        self.isNetworkLoggingEnabled = isNetworkLoggingEnabled
    }
}

extension ApeConfig {
    /// Build header dict cuối cùng cho mỗi request.
    /// Internal — không expose ra ngoài SDK.
    ///
    /// Thứ tự (nhánh `.merge`):
    /// 1. `Content-Type` + `Accept` (application/json).
    /// 2. `Authorization: Bearer <accessToken>` (nếu `accessToken != nil`).
    /// 3. `{appNameHeaderKey}: appName` (nếu `appName != nil`).
    /// 4. `x-api-bundleid: bundleId` (nếu `bundleId != nil`).
    /// 5. `x-api-key: apiKey` (nếu `apiKey != nil`).
    /// 6. Merge `customHeaders` (override default).
    /// 7. Inject `x-api-timestamp` (nếu `timestampConfig != nil` và caller chưa set).
    /// 8. Inject `x-api-signature` (nếu `signatureProvider != nil`).
    /// 9. Apply `extra` (per-request, override mọi thứ phía trên).
    ///
    /// - Parameters:
    ///   - method: HTTP method (cho signature).
    ///   - path: relative path (cho signature).
    ///   - body: request body (cho signature).
    ///   - extra: per-request header override.
    ///   - timestamp: nếu có, inject vào `timestampConfig.headerName`.
    ///   - accessToken: snapshot token đọc từ `tokenStore` (HTTPClient lo).
    func buildHeaders(
        method: String = "GET",
        path: String = "",
        body: Data? = nil,
        extra: [String: String] = [:],
        timestamp: Int? = nil,
        accessToken: String? = nil
    ) -> [String: String] {
        var headers: [String: String]

        switch headerMode {
        case .merge:
            headers = [
                "Content-Type": "application/json",
                "Accept": "application/json"
            ]
            if let appName {
                headers[appNameHeaderKey] = appName
            }
            if let bundleId {
                headers["x-api-bundleid"] = bundleId
            }
            if let apiKey {
                headers["x-api-key"] = apiKey
            }
            if let accessToken {
                headers["Authorization"] = "Bearer \(accessToken)"
            }
            for (k, v) in customHeaders { headers[k] = v }

        case .customOnly:
            headers = customHeaders
        }

        // Timestamp (chỉ inject nếu caller chưa tự set)
        if let ts = timestamp,
           let tsConfig = timestampConfig,
           headers[tsConfig.headerName] == nil {
            headers[tsConfig.headerName] = String(ts)
        }

        // Signature: ưu tiên signingConfig (RSA-PKCS1 built-in), fallback signatureProvider closure.
        // Chỉ inject nếu caller chưa tự set.
        if headers["x-api-signature"] == nil {
            let resolvedTs = timestamp ?? Int(Date().timeIntervalSince1970 * 1000)
            if let signingConfig, let apiKey {
                let nonce = signingConfig.nonceProvider?()
                if let sig = try? SignatureBuilder.rsaPKCS1(
                    apiKey: apiKey,
                    publicKeyPEM: signingConfig.publicKeyPEM,
                    timestamp: resolvedTs,
                    nonce: nonce
                ) {
                    headers["x-api-signature"] = sig
                }
            } else if let provider = signatureProvider {
                headers["x-api-signature"] = provider(method, path, body, resolvedTs)
            }
        }

        // per-request extra override mọi thứ
        for (k, v) in extra { headers[k] = v }

        return headers
    }
}
