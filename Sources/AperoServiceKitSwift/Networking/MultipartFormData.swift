import Foundation

/// Một part trong multipart/form-data body.
///
/// Có 2 dạng:
/// - `text`: field text bình thường (vd: caption, model name)
/// - `file`: file binary (ảnh, document, ...)
public enum MultipartPart: Sendable {
    case text(name: String, value: String)
    case file(name: String, filename: String, mimeType: String, data: Data)

    public static func image(
        name: String = "file",
        filename: String,
        data: Data,
        mimeType: String = "image/jpeg"
    ) -> MultipartPart {
        .file(name: name, filename: filename, mimeType: mimeType, data: data)
    }
}

/// Builder cho multipart/form-data body. Internal — chỉ SDK dùng.
struct MultipartFormData {
    let boundary: String
    private(set) var body: Data

    init(boundary: String = "QwenKit.Boundary.\(UUID().uuidString)") {
        self.boundary = boundary
        self.body = Data()
    }

    static func build(parts: [MultipartPart]) -> MultipartFormData {
        var form = MultipartFormData()
        for part in parts {
            form.append(part)
        }
        form.finalize()
        return form
    }

    var contentType: String {
        "multipart/form-data; boundary=\(boundary)"
    }

    private mutating func append(_ part: MultipartPart) {
        switch part {
        case .text(let name, let value):
            appendBoundary()
            appendString("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n")
            appendString(value)
            appendString("\r\n")

        case .file(let name, let filename, let mimeType, let data):
            appendBoundary()
            appendString(
                "Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n"
            )
            appendString("Content-Type: \(mimeType)\r\n\r\n")
            body.append(data)
            appendString("\r\n")
        }
    }

    private mutating func finalize() {
        appendString("--\(boundary)--\r\n")
    }

    private mutating func appendBoundary() {
        appendString("--\(boundary)\r\n")
    }

    private mutating func appendString(_ s: String) {
        if let d = s.data(using: .utf8) { body.append(d) }
    }
}

/// Heuristic guess MIME type từ extension. Internal helper cho upload helpers.
enum MimeTypeGuesser {
    static func mimeType(forPathExtension ext: String) -> String {
        switch ext.lowercased() {
        case "jpg", "jpeg": return "image/jpeg"
        case "png":         return "image/png"
        case "gif":         return "image/gif"
        case "heic":        return "image/heic"
        case "heif":        return "image/heif"
        case "webp":        return "image/webp"
        case "bmp":         return "image/bmp"
        case "tiff", "tif": return "image/tiff"
        case "pdf":         return "application/pdf"
        case "json":        return "application/json"
        case "txt":         return "text/plain"
        case "csv":         return "text/csv"
        case "html", "htm": return "text/html"
        case "mp3":         return "audio/mpeg"
        case "wav":         return "audio/wav"
        case "m4a":         return "audio/mp4"
        case "mp4":         return "video/mp4"
        case "mov":         return "video/quicktime"
        case "zip":         return "application/zip"
        default:            return "application/octet-stream"
        }
    }
}
