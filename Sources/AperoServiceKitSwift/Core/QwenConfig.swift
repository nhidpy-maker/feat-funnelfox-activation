import Foundation

/// Quyết định cách build header cuối cùng cho mỗi request.
public enum HeaderMode: Sendable {
    /// (Mặc định) Merge default header SDK (Authorization, X-App-Name, Content-Type, Accept)
    /// với `customHeaders`. `customHeaders` override default nếu trùng tên.
    case merge

    /// CHỈ dùng `customHeaders` — bỏ toàn bộ default của SDK.
    /// Dùng khi caller muốn full control (vd: app đã có header signature riêng,
    /// hoặc không cần Authorization Bearer).
    case customOnly
}

/// Cấu hình endpoint timestamp.
/// SDK sẽ tự fetch + cache timestamp khi `QwenClient` init nếu config này được set.
public struct TimestampConfig: Sendable {

    /// Path relative so với `baseURL` (vd: "api/timestamp").
    public let path: String

    /// Tên header sẽ inject timestamp (mặc định `x-api-timestamp`).
    public let headerName: String

    /// Closure parse response Data → Int (epoch ms hoặc s tùy server).
    /// Default parser handle schema `{data: {timestamp: Int}}` của Notica.
    public let parser: @Sendable (Data) throws -> Int

    public init(
        path: String,
        headerName: String = "x-api-timestamp",
        parser: @escaping @Sendable (Data) throws -> Int = TimestampConfig.defaultParser
    ) {
        self.path = path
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
            throw QwenError.decodingFailed(
                underlying: NSError(
                    domain: "QwenKit.Timestamp",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Missing data.timestamp in response"]
                )
            )
        }
        return ts
    }
}

/// Configuration for `QwenClient`.
///
/// Tạo một `QwenConfig` rồi truyền vào `QwenClient(config:)` để khởi tạo SDK.
public struct QwenConfig: Sendable {

    /// API key cấp bởi inhouse Qwen service. Dùng làm Bearer token nếu `headerMode == .merge`.
    public let apiKey: String

    /// Tên app gọi SDK (sẽ được nạp vào header `X-App-Name` nếu `headerMode == .merge`).
    public let appName: String

    /// Base URL của inhouse endpoint.
    public let baseURL: URL

    /// Custom headers bổ sung.
    /// - `.merge`: override default headers
    /// - `.customOnly`: là toàn bộ headers
    public let customHeaders: [String: String]

    /// Cách build header cho mỗi request. Mặc định `.merge`.
    public let headerMode: HeaderMode

    /// Cấu hình endpoint timestamp. Nếu set, SDK sẽ:
    /// 1. Fetch timestamp 1 lần khi `QwenClient` được tạo (background).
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
    /// Nếu nil → SDK không khởi tạo background session, gọi `backgroundUpload*` sẽ throw `.invalidURL` (đổi sau).
    ///
    /// Apple yêu cầu identifier **unique per app**. Vd: `"vn.apero.MyApp.qwenkit.bg"`.
    /// Cùng identifier phải được dùng lại khi handle `application(_:handleEventsForBackgroundURLSession:)`.
    public let backgroundSessionIdentifier: String?

    public init(
        apiKey: String,
        appName: String,
        baseURL: URL,
        customHeaders: [String: String] = [:],
        headerMode: HeaderMode = .merge,
        timestampConfig: TimestampConfig? = nil,
        timeoutInterval: TimeInterval = 60,
        streamTimeoutInterval: TimeInterval = 300,
        sessionConfiguration: URLSessionConfiguration = .default,
        backgroundSessionIdentifier: String? = nil
    ) {
        self.apiKey = apiKey
        self.appName = appName
        self.baseURL = baseURL
        self.customHeaders = customHeaders
        self.headerMode = headerMode
        self.timestampConfig = timestampConfig
        self.timeoutInterval = timeoutInterval
        self.streamTimeoutInterval = streamTimeoutInterval
        self.sessionConfiguration = sessionConfiguration
        self.backgroundSessionIdentifier = backgroundSessionIdentifier
    }
}

extension QwenConfig {
    /// Build header dict cuối cùng cho mỗi request.
    /// Internal — không expose ra ngoài SDK.
    ///
    /// - Parameters:
    ///   - extra: per-request header override
    ///   - timestamp: nếu có, inject vào header `timestampConfig.headerName`
    func buildHeaders(
        extra: [String: String] = [:],
        timestamp: Int? = nil
    ) -> [String: String] {
        var headers: [String: String]

        switch headerMode {
        case .merge:
            headers = [
                "Authorization": "Bearer \(apiKey)",
                "X-App-Name": appName,
                "Content-Type": "application/json",
                "Accept": "application/json"
            ]
            for (k, v) in customHeaders { headers[k] = v }

        case .customOnly:
            headers = customHeaders
        }

        // Inject timestamp (nếu enabled) — KHÔNG override nếu caller đã tự set
        if let ts = timestamp,
           let tsConfig = timestampConfig,
           headers[tsConfig.headerName] == nil {
            headers[tsConfig.headerName] = String(ts)
        }

        // per-request extra override mọi thứ
        for (k, v) in extra { headers[k] = v }

        return headers
    }
}
