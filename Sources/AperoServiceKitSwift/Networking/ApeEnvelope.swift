import Foundation

/// Wrapper response chuẩn của Apero learning API:
/// `{ statusCode, message, data, timestamp, path, traceId }`.
///
/// Internal — `HTTPClient.sendUnwrapped` đọc envelope rồi trả `data: T` cho caller.
struct ApeEnvelope<T: Decodable>: Decodable {
    let statusCode: Int?
    let message: String?
    let data: T?
    let traceId: String?
    let path: String?
}

/// Wrapper error response chuẩn:
/// `{ statusCode, message, errorCode, timestamp, path, correlationId }`.
///
/// Internal — `HTTPClient.validate` cố decode shape này khi response non-2xx;
/// nếu được → throw `.api(...)` / `.unauthorized(...)`; nếu fail → fallback `.server(...)`.
struct ApeErrorEnvelope: Decodable {
    let statusCode: Int?
    let message: String?
    let errorCode: String?
    let correlationId: String?
    let path: String?
}
