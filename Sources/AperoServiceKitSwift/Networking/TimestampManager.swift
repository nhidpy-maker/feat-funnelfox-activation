import Foundation

/// Thread-safe cache + fetch logic cho server timestamp.
///
/// Lifecycle:
/// 1. `ApeClient.init` → spawn Task gọi `prewarm()` background.
/// 2. Mỗi request gọi `currentTimestamp()` → trả về cache hoặc fallback local time.
/// 3. Nếu nhận `ERR05` (signature expired), `HTTPClient` tự gọi `refresh()` + retry 1 lần.
///
/// Đây là `actor` → mọi access tự động thread-safe.
actor TimestampManager {

    private let config: TimestampConfig
    private let baseURL: URL
    private let session: URLSession
    private var cachedTimestamp: Int?
    private var hasPrewarmed: Bool = false

    init(config: TimestampConfig, baseURL: URL, session: URLSession) {
        self.config = config
        self.baseURL = baseURL
        self.session = session
    }

    /// Trả về timestamp đang cache, hoặc local time nếu chưa có.
    /// Đơn vị: milliseconds.
    func currentTimestamp() -> Int {
        cachedTimestamp ?? Self.localTimestampMillis()
    }

    /// Fetch + cache server timestamp. Gọi khi `ApeClient` init.
    /// Không throw — fail-silent với fallback local time.
    func prewarm() async {
        guard !hasPrewarmed else { return }
        hasPrewarmed = true
        await refresh()
    }

    /// Force refresh timestamp từ server. Caller có thể gọi explicit.
    /// Fail-silent: nếu fetch fail, giữ nguyên cache cũ (hoặc fallback local time).
    func refresh() async {
        do {
            let server = try await fetchServerTimestamp()
            cachedTimestamp = Int(server.timestamp)
        } catch {
            if cachedTimestamp == nil {
                cachedTimestamp = Self.localTimestampMillis()
            }
        }
    }

    /// Fetch full `ServerTimestamp` (epoch ms + ISO). Throw nếu fetch/parse fail.
    /// Đồng thời update cache khi success — dùng cho cả `ApeClient.serverTimestamp()`
    /// và `refresh()`.
    func fetchServerTimestamp() async throws -> ServerTimestamp {
        let url = baseURL.appendingPathComponent(config.path)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ApeError.transport(underlying: error)
        }
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw ApeError.server(
                statusCode: (response as? HTTPURLResponse)?.statusCode ?? -1,
                body: String(data: data, encoding: .utf8)
            )
        }
        // Parse full envelope (`data.timestamp` + `data.timestampIso`).
        let server = try Self.parseServerTimestamp(data: data, fallbackParser: config.parser)
        cachedTimestamp = Int(server.timestamp)
        return server
    }

    // MARK: - Private

    private static func parseServerTimestamp(
        data: Data,
        fallbackParser: @Sendable (Data) throws -> Int
    ) throws -> ServerTimestamp {
        struct Wrapper: Decodable {
            struct Inner: Decodable {
                let timestamp: Int64?
                let timestampIso: String?
            }
            let data: Inner?
        }
        if let decoded = try? JSONDecoder().decode(Wrapper.self, from: data),
           let ts = decoded.data?.timestamp {
            return ServerTimestamp(
                timestamp: ts,
                timestampIso: decoded.data?.timestampIso ?? ""
            )
        }
        // Fallback dùng custom parser của TimestampConfig (giữ tương thích cũ).
        let ts = try fallbackParser(data)
        return ServerTimestamp(timestamp: Int64(ts), timestampIso: "")
    }

    private static func localTimestampMillis() -> Int {
        Int(Date().timeIntervalSince1970 * 1000)
    }
}
