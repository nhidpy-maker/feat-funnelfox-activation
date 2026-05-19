import Foundation

/// Mô tả một endpoint của Qwen API. Internal — chỉ dùng nội bộ SDK.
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
    /// - Parameter timestamp: nếu có, inject vào header (qua `config.buildHeaders`).
    func makeRequest(
        config: QwenConfig,
        streaming: Bool,
        timestamp: Int? = nil
    ) throws -> URLRequest {
        let url = config.baseURL.appendingPathComponent(path)
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: streaming ? config.streamTimeoutInterval : config.timeoutInterval
        )
        request.httpMethod = method.rawValue
        request.httpBody = body

        var headers = config.buildHeaders(extra: extraHeaders, timestamp: timestamp)
        if streaming {
            headers["Accept"] = "text/event-stream"
        }
        for (k, v) in headers {
            request.setValue(v, forHTTPHeaderField: k)
        }
        return request
    }
}
