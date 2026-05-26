import Foundation

/// Tất cả error mà SDK có thể throw ra ngoài.
public enum ApeError: Error, Sendable {
    /// URL không build được từ config.
    case invalidURL

    /// Encode request body thất bại.
    case encodingFailed(underlying: Error)

    /// Decode response thất bại.
    case decodingFailed(underlying: Error)

    /// Network transport error (timeout, mất mạng,...).
    case transport(underlying: Error)

    /// Server trả về status code không phải 2xx, KHÔNG decode được error envelope.
    /// Dùng khi backend trả response không đúng schema `{errorCode, ...}`.
    case server(statusCode: Int, body: String?)

    /// Response non-2xx có error envelope decode được — có `errorCode` chuẩn.
    /// Caller có thể match `errorCode` để xử lý theo từng case (ERR16, ERR107, ...).
    case api(statusCode: Int, errorCode: String, message: String?, correlationId: String?)

    /// Token invalid / missing — caller phải clear token & redirect login.
    /// Tương ứng `errorCode` `ERR15` (no/malformed token) hoặc `ERR109` (bad signature/version).
    case unauthorized(errorCode: String)

    /// SSE stream bị malformed.
    case malformedStream(reason: String)

    /// Request bị cancel.
    case cancelled

    /// Background upload không khả dụng — `ApeConfig.backgroundSessionIdentifier` chưa được set.
    case backgroundSessionNotConfigured

    /// Lỗi không xác định.
    case unknown(message: String)
}

extension ApeError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL composed from ApeConfig.baseURL"
        case .encodingFailed(let err):
            return "Failed to encode request body: \(err.localizedDescription)"
        case .decodingFailed(let err):
            return "Failed to decode response: \(err.localizedDescription)"
        case .transport(let err):
            return "Network error: \(err.localizedDescription)"
        case .server(let code, let body):
            return "Server returned \(code). Body: \(body ?? "<empty>")"
        case .api(let code, let errorCode, let message, _):
            return "API error \(code) [\(errorCode)]: \(message ?? "<no message>")"
        case .unauthorized(let errorCode):
            return "Unauthorized [\(errorCode)] — caller must clear tokens and re-authenticate"
        case .malformedStream(let reason):
            return "Malformed SSE stream: \(reason)"
        case .cancelled:
            return "Request was cancelled"
        case .backgroundSessionNotConfigured:
            return "Background upload requires ApeConfig.backgroundSessionIdentifier to be set"
        case .unknown(let message):
            return "Unknown error: \(message)"
        }
    }
}

/// Bảng `errorCode` chuẩn của Apero learning API (chỉ để tham chiếu/match).
/// SDK throw `ApeError.api(...)` với raw string — caller match qua enum này
/// hoặc qua raw `errorCode` tùy thích.
public enum ApeErrorCode: String, Sendable, CaseIterable {
    // MARK: Signature errors (ERR01–ERR09)

    /// 400 — Signature payload format invalid (sai `@@@` separator).
    case ERR01
    /// 400 — API key bên trong signature không hợp lệ.
    case ERR02
    /// 400 — `x-api-timestamp` ≠ timestamp embed trong signature payload.
    case ERR03
    /// 400 — Timestamp không phải số (cần Unix ms).
    case ERR04
    /// 400 — Signature đã hết hạn (> 5 phút).
    case ERR05
    /// 400 — Không decrypt được signature (sai RSA public key).
    case ERR06
    /// 503 — API key verification service unreachable.
    case ERR07
    /// 400 — Required signature header missing.
    case ERR08
    /// 400 — Header signature/timestamp rỗng.
    case ERR09

    // MARK: Auth + general errors

    /// 401 — Unauthorized: missing or malformed token.
    case ERR15
    /// 400 — Validation failure (bad input fields).
    case ERR16
    /// 408 — Request timeout.
    case ERR17
    /// 429 — Rate limit exceeded.
    case ERR18
    /// 500 — Internal server error.
    case ERR19
    /// 404 — Route not found.
    case ERR20
    /// 404 — Resource not found.
    case ERR24
    /// 400 — Bad request (generic).
    case ERR100
    /// 408 — Quiz timer expired (`timeQuiz` hết hạn).
    case ERR105
    /// 403 — Forbidden (lesson LOCKED, ...).
    case ERR107
    /// 401 — Access token expired (trigger refresh).
    case ERR108
    /// 401 — Token invalid (signature/version mismatch).
    case ERR109
    /// 409 — Resource already exists.
    case ERR111
}
