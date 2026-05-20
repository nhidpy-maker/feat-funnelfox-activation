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

    init(
        path: String,
        method: HTTPMethod = .post,
        body: Data? = nil,
        extraHeaders: [String: String] = [:]
    ) {
        self.path = path
        self.method = method
        self.body = body
        self.extraHeaders = extraHeaders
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
        let url: URL
        if let qIndex = path.firstIndex(of: "?") {
            // Path đã chứa query — append component cho phần trước `?` rồi gắn query thô.
            let pathPart = String(path[..<qIndex])
            let queryPart = String(path[path.index(after: qIndex)...])
            let baseAppended = config.baseURL.appendingPathComponent(pathPart)
            guard var components = URLComponents(url: baseAppended, resolvingAgainstBaseURL: false) else {
                throw ApeError.invalidURL
            }
            components.percentEncodedQuery = queryPart
            guard let composed = components.url else {
                throw ApeError.invalidURL
            }
            url = composed
        } else {
            url = config.baseURL.appendingPathComponent(path)
        }
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: streaming ? config.streamTimeoutInterval : config.timeoutInterval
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
