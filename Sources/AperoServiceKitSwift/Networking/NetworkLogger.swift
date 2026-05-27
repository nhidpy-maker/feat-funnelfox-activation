import Foundation
import os

/// Logger nội bộ cho tầng networking. In request/response qua Apple unified logging
/// (`os.Logger`) — xem trong Console.app hoặc Xcode debug console, lọc theo
/// `subsystem: vn.apero.AperoServiceKit`.
///
/// - Mặc định **tự bật ở DEBUG**, tắt ở RELEASE (xem `defaultEnabled`).
///   Có thể ép bật/tắt qua `ApeConfig.isNetworkLoggingEnabled`.
/// - Các header nhạy cảm (`Authorization`, `x-api-key`, `x-api-signature`) luôn
///   được **redact** trước khi in.
/// - Khi `isEnabled == false`, mọi method return ngay → gần như zero overhead.
struct NetworkLogger: Sendable {

    static let subsystem = "vn.apero.AperoServiceKit"

    private let logger = Logger(subsystem: NetworkLogger.subsystem, category: "Network")

    /// Bật/tắt logging.
    let isEnabled: Bool

    /// Độ dài tối đa của body (request/response) được in ra; phần dư bị cắt.
    private let maxBodyLength = 4_000

    init(isEnabled: Bool) {
        self.isEnabled = isEnabled
    }

    // MARK: - Mặc định theo build configuration

    /// `true` ở build DEBUG, `false` ở RELEASE.
    static var defaultEnabled: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    // MARK: - Correlation id

    /// Counter tăng dần, dùng để ghép cặp request ↔ response trong log.
    private static let counter = OSAllocatedUnfairLock(initialState: 0)

    /// Lấy id tiếp theo cho 1 request. Thread-safe.
    static func nextID() -> Int {
        counter.withLock { value in
            value += 1
            return value
        }
    }

    // MARK: - Request / Response

    /// Log 1 request sắp gửi đi.
    func logRequest(id: Int, request: URLRequest, body: Data? = nil) {
        guard isEnabled else { return }
        let method = request.httpMethod ?? "?"
        let url = request.url?.absoluteString ?? "?"
        let headers = Self.redactedHeaders(request.allHTTPHeaderFields)
        let bodyData = body ?? request.httpBody
        let bodyStr = truncated(bodyData)
        logger.debug("""
        ▶︎ #\(id, privacy: .public) \(method, privacy: .public) \(url, privacy: .public)
          headers: \(headers, privacy: .public)
          body: \(bodyStr, privacy: .public)
        """)
    }

    /// Log response (non-stream) đã nhận về.
    func logResponse(id: Int, response: URLResponse, data: Data?, elapsed: TimeInterval) {
        guard isEnabled else { return }
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        let bodyStr = truncated(data)
        logger.debug("""
        ◀︎ #\(id, privacy: .public) \(status, privacy: .public) (\(Self.ms(elapsed), privacy: .public) ms)
          body: \(bodyStr, privacy: .public)
        """)
    }

    /// Log khi stream SSE đã mở (validate header xong).
    func logStreamOpen(id: Int, response: URLResponse, elapsed: TimeInterval) {
        guard isEnabled else { return }
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        logger.debug("◀︎ #\(id, privacy: .public) stream open \(status, privacy: .public) (\(Self.ms(elapsed), privacy: .public) ms)")
    }

    /// Log khi bắt đầu 1 upload mà SDK không cầm sẵn `URLRequest` (vd background upload).
    func logUploadStart(id: Int, method: String, url: String, bytes: Int) {
        guard isEnabled else { return }
        logger.debug("▶︎ #\(id, privacy: .public) \(method, privacy: .public) \(url, privacy: .public) (\(bytes, privacy: .public) bytes upload)")
    }

    /// Log kết quả upload (foreground/background/presigned PUT).
    func logUploadResult(id: Int, response: URLResponse?, bytesSent: Int, elapsed: TimeInterval) {
        guard isEnabled else { return }
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        logger.debug("◀︎ #\(id, privacy: .public) upload done \(status, privacy: .public) (\(bytesSent, privacy: .public) bytes, \(Self.ms(elapsed), privacy: .public) ms)")
    }

    /// Log 1 error xảy ra cho request `id`.
    func logError(id: Int, error: Error, elapsed: TimeInterval? = nil) {
        guard isEnabled else { return }
        let suffix = elapsed.map { " (\(Self.ms($0)) ms)" } ?? ""
        logger.error("✖︎ #\(id, privacy: .public)\(suffix, privacy: .public) \(String(describing: error), privacy: .public)")
    }

    // MARK: - Retry / refresh

    /// Log khi request được retry do lỗi transient.
    func logRetry(attempt: Int, delay: TimeInterval, error: Error) {
        guard isEnabled else { return }
        logger.debug("↻ retry #\(attempt, privacy: .public) sau \(Self.ms(delay), privacy: .public) ms do \(String(describing: error), privacy: .public)")
    }

    /// Log khi refresh timestamp do `ERR05` (signature expired vì clock drift).
    func logTimestampRefresh() {
        guard isEnabled else { return }
        logger.debug("↻ refresh timestamp do ERR05")
    }

    /// Log khi refresh access token do `ERR108`.
    func logTokenRefresh() {
        guard isEnabled else { return }
        logger.debug("↻ refresh access token do ERR108")
    }

    // MARK: - Helpers

    /// Tên các header nhạy cảm cần che (so khớp case-insensitive).
    private static let sensitiveHeaders: Set<String> = [
        "authorization", "x-api-key", "x-api-signature"
    ]

    /// Trả về dict header với value của các header nhạy cảm đã được mask.
    static func redactedHeaders(_ headers: [String: String]?) -> [String: String] {
        guard let headers else { return [:] }
        var result: [String: String] = [:]
        for (key, value) in headers {
            if sensitiveHeaders.contains(key.lowercased()) {
                result[key] = mask(value)
            } else {
                result[key] = value
            }
        }
        return result
    }

    /// Mask 1 giá trị nhạy cảm: giữ vài ký tự đầu/cuối để vẫn debug được,
    /// nhưng không lộ toàn bộ secret.
    static func mask(_ value: String) -> String {
        let len = value.count
        guard len > 8 else { return "•••• (len=\(len))" }
        let prefix = value.prefix(4)
        let suffix = value.suffix(4)
        return "\(prefix)…\(suffix) (len=\(len))"
    }

    /// Decode body thành String, cắt nếu vượt `maxBodyLength`.
    private func truncated(_ data: Data?) -> String {
        guard let data, !data.isEmpty else { return "<empty>" }
        guard let str = String(data: data, encoding: .utf8) else {
            return "<\(data.count) bytes binary>"
        }
        if str.count > maxBodyLength {
            let head = str.prefix(maxBodyLength)
            return "\(head)… (\(data.count) bytes total)"
        }
        return str
    }

    /// Format khoảng thời gian (giây) thành mili-giây làm tròn.
    private static func ms(_ seconds: TimeInterval) -> Int {
        Int((seconds * 1000).rounded())
    }
}
