import Foundation

/// Response `GET /upload/presigned-url`.
public struct PresignedURLResponse: Codable, Sendable, Equatable {
    /// URL S3 đã ký — caller `PUT` raw binary lên URL này.
    public let url: URL
    /// Đường dẫn (S3 key) tương ứng — dùng làm `audioUrl` khi gửi session turn.
    public let path: String

    public init(url: URL, path: String) {
        self.url = url
        self.path = path
    }
}
