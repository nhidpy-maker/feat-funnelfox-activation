import Foundation

/// Response `GET /upload/presigned-url`.
public struct PresignedURLResponse: Codable, Sendable, Equatable {
    /// URL S3 đã ký — caller `PUT` raw binary lên URL này.
    public let url: URL
    /// Key tương ứng trên S3 — dùng làm `audioUrl` khi gửi session turn.
    public let key: String
    /// Số giây URL còn hiệu lực.
    public let expiresIn: Int

    public init(url: URL, key: String, expiresIn: Int) {
        self.url = url
        self.key = key
        self.expiresIn = expiresIn
    }
}
