import Foundation

public enum NetworkError: Error, LocalizedError, Sendable {
    case invalidURL
    case invalidResponse
    case http(statusCode: Int, data: Data?)
    case transport(any Error & Sendable)
    case decoding(any Error & Sendable)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL không hợp lệ."
        case .invalidResponse:
            return "Phản hồi từ máy chủ không hợp lệ."
        case .http(let statusCode, _):
            return "Máy chủ trả về lỗi \(statusCode)."
        case .transport(let error):
            return "Lỗi kết nối: \(error.localizedDescription)"
        case .decoding:
            return "Không thể giải mã dữ liệu trả về."
        }
    }
}
