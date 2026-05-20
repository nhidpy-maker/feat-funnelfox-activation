import Foundation

/// Chính sách retry cho upload.
///
/// Mặc định: 3 lần retry, exponential backoff (1s → 2s → 4s), cap 30s.
/// Chỉ retry các lỗi tạm thời: transport (timeout, mất mạng) và server 5xx.
public struct RetryPolicy: Sendable {

    /// Số lần retry tối đa (không tính lần đầu). `0` = không retry.
    public let maxRetries: Int

    /// Delay cơ sở cho exponential backoff (giây). Lần retry thứ n: `base * 2^(n-1)`.
    public let baseDelay: TimeInterval

    /// Cap tối đa cho mỗi lần delay (giây). Tránh chờ quá lâu.
    public let maxDelay: TimeInterval

    /// Jitter ngẫu nhiên thêm vào delay để tránh thundering herd.
    /// Range `[0, jitter]` giây được cộng vào mỗi delay. `0` = tắt jitter.
    public let jitter: TimeInterval

    public init(
        maxRetries: Int = 3,
        baseDelay: TimeInterval = 1.0,
        maxDelay: TimeInterval = 30.0,
        jitter: TimeInterval = 0.5
    ) {
        self.maxRetries = max(0, maxRetries)
        self.baseDelay = max(0, baseDelay)
        self.maxDelay = max(baseDelay, maxDelay)
        self.jitter = max(0, jitter)
    }

    /// Policy không retry (1 lần thử duy nhất).
    public static let none = RetryPolicy(maxRetries: 0, baseDelay: 0, maxDelay: 0, jitter: 0)

    /// Policy mặc định: 3 retry, exponential 1s → 2s → 4s, jitter 0.5s.
    public static let `default` = RetryPolicy()

    /// Policy aggressive: 5 retry, exponential 0.5s → 1s → 2s → 4s → 8s.
    public static let aggressive = RetryPolicy(maxRetries: 5, baseDelay: 0.5, maxDelay: 60, jitter: 1.0)

    /// Tính delay cho lần retry thứ `attempt` (1-indexed).
    func delay(forAttempt attempt: Int) -> TimeInterval {
        guard attempt >= 1 else { return 0 }
        let exponential = baseDelay * pow(2.0, Double(attempt - 1))
        let capped = min(exponential, maxDelay)
        let extra = jitter > 0 ? Double.random(in: 0...jitter) : 0
        return capped + extra
    }

    /// Quyết định có nên retry với lỗi này không.
    /// Quy tắc:
    /// - `.transport`: retry (timeout, mất mạng)
    /// - `.server` / `.api` với code 5xx: retry
    /// - `.server` / `.api` với code 4xx: KHÔNG retry (lỗi logic caller)
    /// - `.unauthorized`: KHÔNG retry (xử lý ở `withAuth401Retry` riêng, hoặc bubble cho caller)
    /// - `.cancelled`: KHÔNG retry (caller chủ động hủy)
    /// - `.decodingFailed`, `.encodingFailed`, `.malformedStream`, `.invalidURL`: KHÔNG retry
    static func shouldRetry(_ error: Error) -> Bool {
        guard let apeError = error as? ApeError else {
            // Lỗi lạ (không phải ApeError) → coi như transient, thử lại
            return true
        }
        switch apeError {
        case .transport:
            return true
        case .server(let code, _):
            return (500...599).contains(code)
        case .api(let code, _, _, _):
            return (500...599).contains(code)
        case .unauthorized,
             .cancelled,
             .decodingFailed,
             .encodingFailed,
             .malformedStream,
             .invalidURL,
             .backgroundSessionNotConfigured,
             .unknown:
            return false
        }
    }
}
