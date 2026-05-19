import Foundation

/// Tất cả error mà SDK có thể throw ra ngoài.
public enum QwenError: Error, Sendable {
    /// URL không build được từ config.
    case invalidURL

    /// Encode request body thất bại.
    case encodingFailed(underlying: Error)

    /// Decode response thất bại.
    case decodingFailed(underlying: Error)

    /// Network transport error (timeout, mất mạng,...).
    case transport(underlying: Error)

    /// Server trả về status code không phải 2xx.
    case server(statusCode: Int, body: String?)

    /// SSE stream bị malformed.
    case malformedStream(reason: String)

    /// Request bị cancel.
    case cancelled

    /// Background upload không khả dụng — `QwenConfig.backgroundSessionIdentifier` chưa được set.
    case backgroundSessionNotConfigured

    /// Lỗi không xác định.
    case unknown(message: String)
}

extension QwenError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL composed from QwenConfig.baseURL"
        case .encodingFailed(let err):
            return "Failed to encode request body: \(err.localizedDescription)"
        case .decodingFailed(let err):
            return "Failed to decode response: \(err.localizedDescription)"
        case .transport(let err):
            return "Network error: \(err.localizedDescription)"
        case .server(let code, let body):
            return "Server returned \(code). Body: \(body ?? "<empty>")"
        case .malformedStream(let reason):
            return "Malformed SSE stream: \(reason)"
        case .cancelled:
            return "Request was cancelled"
        case .backgroundSessionNotConfigured:
            return "Background upload requires QwenConfig.backgroundSessionIdentifier to be set"
        case .unknown(let message):
            return "Unknown error: \(message)"
        }
    }
}
