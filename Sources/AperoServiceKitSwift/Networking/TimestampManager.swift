import Foundation

/// Thread-safe cache + fetch logic cho server timestamp.
///
/// Lifecycle:
/// 1. `QwenClient.init` → spawn Task gọi `prewarm()` background.
/// 2. Mỗi request gọi `currentTimestamp()` → trả về cache hoặc fallback local time.
/// 3. Nếu fetch fail, log + fallback `Date().timeIntervalSince1970 * 1000`.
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

    /// Fetch + cache server timestamp. Gọi khi `QwenClient` init.
    /// Không throw — fail-silent với fallback local time.
    func prewarm() async {
        guard !hasPrewarmed else { return }
        hasPrewarmed = true
        await refresh()
    }

    /// Force refresh timestamp từ server. Caller có thể gọi explicit.
    /// Fail-silent: nếu fetch fail, giữ nguyên cache cũ (hoặc nil).
    func refresh() async {
        do {
            let ts = try await fetchFromServer()
            cachedTimestamp = ts
        } catch {
            // Fallback: nếu chưa có cache nào, set local time
            if cachedTimestamp == nil {
                cachedTimestamp = Self.localTimestampMillis()
            }
        }
    }

    // MARK: - Private

    private func fetchFromServer() async throws -> Int {
        let url = baseURL.appendingPathComponent(config.path)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw QwenError.server(
                statusCode: (response as? HTTPURLResponse)?.statusCode ?? -1,
                body: String(data: data, encoding: .utf8)
            )
        }
        return try config.parser(data)
    }

    private static func localTimestampMillis() -> Int {
        Int(Date().timeIntervalSince1970 * 1000)
    }
}
