import Foundation

/// Service phụ trách `/upload/*` + flow presigned PUT lên S3.
///
/// Flow chuẩn (xem `uploadAudio` / `uploadFile`):
/// 1. `GET /upload/presigned-url?fileName=...&contentType=...` → `{url, key}`.
/// 2. `PUT <url>` raw binary lên S3 (bypass `baseURL`/auth header SDK).
/// 3. Trả `key` để dùng làm `audioUrl` trong session turn.
public actor UploadService {

    private let http: HTTPClient

    init(http: HTTPClient) {
        self.http = http
    }

    /// `GET /upload/presigned-url`. No auth required.
    public func presignedURL(
        fileName: String,
        contentType: String,
        size: Int? = nil
    ) async throws -> PresignedURLResponse {
        let encodedFileName = fileName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? fileName
        let encodedContentType = contentType.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? contentType
        var qs = "fileName=\(encodedFileName)&contentType=\(encodedContentType)"
        if let size {
            qs += "&size=\(size)"
        }
        let endpoint = Endpoint(path: "upload/presigned-url?\(qs)", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: PresignedURLResponse.self)
    }

    /// Upload audio (mp3/wav/m4a/...) lên S3 qua presigned URL. Trả `key` S3.
    /// `onProgress` báo fraction [0, 1] — gọi trên background queue, caller tự bridge UI.
    public func uploadAudio(
        data: Data,
        fileName: String,
        contentType: String,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> String {
        let presigned = try await presignedURL(
            fileName: fileName,
            contentType: contentType,
            size: data.count
        )
        _ = try await http.putAbsolute(
            url: presigned.url,
            body: data,
            contentType: contentType,
            onProgress: onProgress
        )
        return presigned.key
    }

    /// Upload 1 file từ URL local (đọc data từ disk). Trả `key` S3.
    public func uploadFile(
        fileURL: URL,
        contentType: String,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> String {
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw ApeError.encodingFailed(underlying: error)
        }
        return try await uploadAudio(
            data: data,
            fileName: fileURL.lastPathComponent,
            contentType: contentType,
            onProgress: onProgress
        )
    }
}
