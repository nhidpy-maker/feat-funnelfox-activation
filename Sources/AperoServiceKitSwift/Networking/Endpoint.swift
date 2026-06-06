import Foundation

/// Mô tả một endpoint của Apero API. Internal — chỉ dùng nội bộ SDK.
enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

struct Endpoint {
    let path: String
    let method: HTTPMethod
    let body: Data?
    let extraHeaders: [String: String]
    let queryItems: [URLQueryItem]
    /// Override timeout cho riêng request này (giây). `nil` → dùng timeout từ `ApeConfig`
    /// (`timeoutInterval` / `streamTimeoutInterval` tùy cờ `streaming`). Dùng cho các endpoint
    /// xử lý đồng bộ lâu hơn mặc định, vd `POST /tts` (§16) có thể tới 60s.
    let timeoutOverride: TimeInterval?

    init(
        path: String,
        method: HTTPMethod = .post,
        body: Data? = nil,
        extraHeaders: [String: String] = [:],
        queryItems: [URLQueryItem] = [],
        timeoutOverride: TimeInterval? = nil
    ) {
        self.path = path
        self.method = method
        self.body = body
        self.extraHeaders = extraHeaders
        self.queryItems = queryItems
        self.timeoutOverride = timeoutOverride
    }
}

extension Endpoint {
    /// Build URLRequest với config.
    /// - Parameters:
    ///   - timestamp: nếu có, inject vào header (qua `config.buildHeaders`).
    ///   - accessToken: snapshot từ `tokenStore` (HTTPClient lo). Truyền cho buildHeaders để
    ///     SDK build `Authorization: Bearer ...`.
    func makeRequest(
        config: ApeConfig,
        streaming: Bool,
        timestamp: Int? = nil,
        accessToken: String? = nil
    ) throws -> URLRequest {
        // Build URL: path có thể chứa query thô (legacy) hoặc dùng queryItems (preferred).
        let cleanPath: String
        var embeddedItems: [URLQueryItem] = []
        if let qIndex = path.firstIndex(of: "?") {
            cleanPath = String(path[..<qIndex])
            let rawQuery = String(path[path.index(after: qIndex)...])
            // Parse query thô thành URLQueryItem để merge chung với queryItems.
            embeddedItems = rawQuery
                .split(separator: "&", omittingEmptySubsequences: true)
                .compactMap { pair -> URLQueryItem? in
                    let parts = pair.split(separator: "=", maxSplits: 1)
                    guard let name = parts.first.map(String.init) else { return nil }
                    let value = parts.count > 1 ? String(parts[1]) : nil
                    return URLQueryItem(
                        name: name.removingPercentEncoding ?? name,
                        value: value.flatMap { $0.removingPercentEncoding ?? $0 }
                    )
                }
        } else {
            cleanPath = path
        }
        let allItems = embeddedItems + queryItems
        let baseAppended = config.baseURL.appendingPathComponent(cleanPath)
        let url: URL
        if allItems.isEmpty {
            url = baseAppended
        } else {
            guard var components = URLComponents(url: baseAppended, resolvingAgainstBaseURL: false) else {
                throw ApeError.invalidURL
            }
            components.queryItems = allItems
            guard let composed = components.url else {
                throw ApeError.invalidURL
            }
            url = composed
        }
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: timeoutOverride ?? (streaming ? config.streamTimeoutInterval : config.timeoutInterval)
        )
        request.httpMethod = method.rawValue
        request.httpBody = body

        var headers = config.buildHeaders(
            method: method.rawValue,
            path: path,
            body: body,
            extra: extraHeaders,
            timestamp: timestamp,
            accessToken: accessToken
        )
        if streaming {
            headers["Accept"] = "text/event-stream"
        }
        for (k, v) in headers {
            request.setValue(v, forHTTPHeaderField: k)
        }
        return request
    }
}
