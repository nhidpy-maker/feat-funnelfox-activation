import Foundation

/// Thread-safe sync logic cho server timestamp theo cơ chế **offset**.
///
/// Thay vì đóng băng giá trị tuyệt đối lấy 1 lần, manager lưu `offset = giờ_server − giờ_máy`
/// tại thời điểm sync. Mỗi request lấy `giờ_máy_hiện_tại + offset` → luôn ra giờ khớp server
/// tươi mà không cần gọi lại endpoint timestamp. Đồng hồ máy chạy đều 1s/1s nên phần "trôi"
/// lấy từ máy, `offset` chỉ bù phần lệch tuyệt đối.
///
/// Lifecycle:
/// 1. `ApeClient.init` → spawn Task gọi `prewarm()` background (sync offset 1 lần).
/// 2. Mỗi request gọi `currentTimestamp()` → giờ máy + offset.
/// 3. Nếu nhận `ERR05` (signature expired), `HTTPClient` tự gọi `refresh()` + retry 1 lần.
/// 4. App về foreground: caller có thể gọi `refreshTimestamp()` để re-sync offset.
///
/// Đây là `actor` → mọi access tự động thread-safe.
actor TimestampManager {

    private let config: TimestampConfig
    private let baseURL: URL
    private let session: URLSession
    /// Chênh lệch (giờ_server − giờ_máy) tại lúc sync, đơn vị ms.
    /// `nil` = chưa sync → `currentTimestamp()` trả giờ máy thuần (tự trôi đúng).
    private var offsetMillis: Int?
    private var hasPrewarmed: Bool = false

    init(config: TimestampConfig, baseURL: URL, session: URLSession) {
        self.config = config
        self.baseURL = baseURL
        self.session = session
    }

    /// Trả về giờ server ước lượng = giờ máy hiện tại + offset.
    /// Chưa sync (offset nil) → giờ máy thuần. Đơn vị: milliseconds.
    func currentTimestamp() -> Int {
        Self.localTimestampMillis() + (offsetMillis ?? 0)
    }

    /// Fetch + cache server timestamp. Gọi khi `ApeClient` init.
    /// Không throw — fail-silent với fallback local time.
    func prewarm() async {
        guard !hasPrewarmed else { return }
        hasPrewarmed = true
        await refresh()
    }

    /// Force re-sync offset từ server. Caller có thể gọi explicit (vd app về foreground).
    /// Fail-silent: nếu fetch fail, giữ nguyên offset cũ (chưa sync thì vẫn nil →
    /// `currentTimestamp()` trả giờ máy thuần).
    func refresh() async {
        _ = try? await fetchServerTimestamp()
    }

    /// Fetch full `ServerTimestamp` (epoch ms + ISO). Throw nếu fetch/parse fail.
    /// Đồng thời cập nhật `offsetMillis` khi success — dùng cho cả
    /// `ApeClient.serverTimestamp()` và `refresh()`.
    func fetchServerTimestamp() async throws -> ServerTimestamp {
        // Precedence: url (verbatim) > baseURL + path.
        let url = config.url ?? baseURL.appendingPathComponent(config.path)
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
        // Tính offset: chụp giờ máy ngay sau khi parse xong (offset thuần, không bù half-RTT).
        offsetMillis = Int(server.timestamp) - Self.localTimestampMillis()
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
