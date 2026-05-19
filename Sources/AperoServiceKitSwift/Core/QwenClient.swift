import Foundation
#if canImport(Combine)
import Combine
#endif

/// Public entry point của QwenKit SDK.
///
/// ### Khởi tạo
/// ```swift
/// let config = QwenConfig(
///     apiKey: "sk-xxx",
///     appName: "MyApp",
///     baseURL: URL(string: "https://qwen.company.com/v1")!
/// )
/// let client = QwenClient(config: config)
/// ```
///
/// ### Streaming chat (async/await)
/// ```swift
/// let request = ChatCompletionRequest(
///     model: "qwen-max",
///     messages: [.user("Xin chào!")],
///     stream: true
/// )
/// for try await chunk in client.streamChat(request) {
///     if let text = chunk.choices.first?.delta.content {
///         print(text, terminator: "")
///     }
/// }
/// ```
public final class QwenClient: @unchecked Sendable {

    private let http: HTTPClient
    private let encoder: JSONEncoder

    public init(config: QwenConfig) {
        self.http = HTTPClient(config: config)
        self.encoder = JSONEncoder()
        // Pre-warm timestamp background. Không await — request đầu tiên
        // có thể fallback local time nếu fetch chưa xong, request sau dùng cache.
        if config.timestampConfig != nil {
            Task.detached { [http] in
                await http.prewarmIfNeeded()
            }
        }
    }

    // MARK: - Timestamp control (public)

    /// Force refresh server timestamp. Caller có thể gọi khi muốn re-sync
    /// (vd: sau khi app từ background về foreground).
    /// No-op nếu `timestampConfig` không được set.
    public func refreshTimestamp() async {
        await http.timestampManager?.refresh()
    }

    /// Trả về timestamp đang cache (ms). Nếu chưa fetch xong → local time.
    /// Useful cho debug hoặc khi caller cần biết SDK đang dùng timestamp gì.
    public func currentTimestamp() async -> Int? {
        await http.timestampManager?.currentTimestamp()
    }

    // MARK: - Streaming: async/await

    /// Streaming chat completion. Trả về `AsyncThrowingStream` các chunk.
    ///
    /// Request sẽ tự động set `stream = true`.
    public func streamChat(
        _ request: ChatCompletionRequest
    ) -> AsyncThrowingStream<ChatCompletionChunk, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let endpoint = try makeChatEndpoint(request: request, stream: true)
                    let (bytes, _) = try await http.bytes(for: endpoint)
                    for try await chunk in SSEParser.chunks(from: bytes) {
                        continuation.yield(chunk)
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: QwenError.cancelled)
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    // MARK: - Streaming: closure-based

    /// Token đại diện cho một streaming request đang chạy. Gọi `.cancel()` để hủy.
    public final class StreamTask: @unchecked Sendable {
        private let task: Task<Void, Never>
        init(task: Task<Void, Never>) { self.task = task }
        public func cancel() { task.cancel() }
    }

    /// Streaming chat completion với closure callback. Trả về `StreamTask` để cancel.
    ///
    /// - Parameters:
    ///   - request: chat request
    ///   - onChunk: được gọi cho mỗi chunk nhận được (trên main queue)
    ///   - onComplete: được gọi khi stream kết thúc (success hoặc error)
    @discardableResult
    public func streamChat(
        _ request: ChatCompletionRequest,
        onChunk: @escaping @Sendable (ChatCompletionChunk) -> Void,
        onComplete: @escaping @Sendable (Result<Void, Error>) -> Void
    ) -> StreamTask {
        let task = Task {
            do {
                for try await chunk in streamChat(request) {
                    onChunk(chunk)
                }
                onComplete(.success(()))
            } catch {
                onComplete(.failure(error))
            }
        }
        return StreamTask(task: task)
    }

    // MARK: - Streaming: Combine

    #if canImport(Combine)
    /// Streaming chat completion dưới dạng Combine Publisher.
    ///
    /// Publisher sẽ emit mỗi chunk, finish khi stream `[DONE]`,
    /// hoặc fail với `QwenError`. Hủy subscription = cancel request.
    public func streamChatPublisher(
        _ request: ChatCompletionRequest
    ) -> AnyPublisher<ChatCompletionChunk, Error> {
        let subject = PassthroughSubject<ChatCompletionChunk, Error>()
        let task = Task {
            do {
                for try await chunk in streamChat(request) {
                    subject.send(chunk)
                }
                subject.send(completion: .finished)
            } catch {
                subject.send(completion: .failure(error))
            }
        }
        return subject
            .handleEvents(receiveCancel: { task.cancel() })
            .eraseToAnyPublisher()
    }
    #endif

    // MARK: - Non-stream chat completion

    /// `POST /chat/completions` — non-streaming chat completion.
    /// Tự set `stream = false` bất kể flag trong request.
    public func chat(_ request: ChatCompletionRequest) async throws -> ChatCompletionResponse {
        let endpoint = try makeChatEndpoint(request: request, stream: false)
        return try await http.send(endpoint, decode: ChatCompletionResponse.self)
    }

    /// `POST /chat/completions` non-stream — trả raw `Data` (JSON từ server).
    public func chatRaw(_ request: ChatCompletionRequest) async throws -> Data {
        let endpoint = try makeChatEndpoint(request: request, stream: false)
        return try await http.sendRaw(endpoint)
    }

    // MARK: - GET

    /// `GET /models` — list các model khả dụng (OpenAI-compatible).
    public func listModels() async throws -> [ModelInfo] {
        let endpoint = Endpoint(path: "models", method: .get)
        let response: ModelsResponse = try await http.send(endpoint, decode: ModelsResponse.self)
        return response.data
    }

    /// Generic GET với decode tự động.
    public func get<T: Decodable>(
        path: String,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = Endpoint(path: path, method: .get, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    /// Generic GET — trả raw `Data`.
    public func getRaw(
        path: String,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = Endpoint(path: path, method: .get, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    // MARK: - POST

    /// Generic POST với body Codable, decode response tự động.
    public func post<Body: Encodable, T: Decodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = try makeJSONEndpoint(path: path, method: .post, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    /// Generic POST với body Codable — trả raw `Data`.
    public func postRaw<Body: Encodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = try makeJSONEndpoint(path: path, method: .post, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// POST với raw `Data` body (caller tự encode + tự set Content-Type qua `extraHeaders`).
    public func postRawData(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = Endpoint(path: path, method: .post, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// POST với raw `Data` body + decode response tự động.
    public func postRawData<T: Decodable>(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = Endpoint(path: path, method: .post, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    // MARK: - PUT

    /// Generic PUT với body Codable, decode response tự động.
    public func put<Body: Encodable, T: Decodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = try makeJSONEndpoint(path: path, method: .put, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    /// Generic PUT — trả raw `Data`.
    public func putRaw<Body: Encodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = try makeJSONEndpoint(path: path, method: .put, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// PUT với raw `Data` body — trả raw `Data`.
    public func putRawData(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = Endpoint(path: path, method: .put, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// PUT với raw `Data` body + decode response tự động.
    public func putRawData<T: Decodable>(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = Endpoint(path: path, method: .put, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    // MARK: - PATCH

    /// Generic PATCH với body Codable, decode response tự động.
    public func patch<Body: Encodable, T: Decodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = try makeJSONEndpoint(path: path, method: .patch, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    /// Generic PATCH — trả raw `Data`.
    public func patchRaw<Body: Encodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = try makeJSONEndpoint(path: path, method: .patch, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// PATCH với raw `Data` body — trả raw `Data`.
    public func patchRawData(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = Endpoint(path: path, method: .patch, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// PATCH với raw `Data` body + decode response tự động.
    public func patchRawData<T: Decodable>(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = Endpoint(path: path, method: .patch, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    // MARK: - DELETE

    /// Generic DELETE với decode response tự động. Optional body (1 số API cần).
    public func delete<T: Decodable>(
        path: String,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = Endpoint(path: path, method: .delete, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    /// DELETE với body Codable + decode tự động.
    public func delete<Body: Encodable, T: Decodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = try makeJSONEndpoint(path: path, method: .delete, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    /// Generic DELETE — trả raw `Data`.
    public func deleteRaw(
        path: String,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = Endpoint(path: path, method: .delete, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// DELETE với body Codable — trả raw `Data`.
    public func deleteRaw<Body: Encodable>(
        path: String,
        body: Body,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = try makeJSONEndpoint(path: path, method: .delete, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// DELETE với raw `Data` body — trả raw `Data`.
    public func deleteRawData(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        let endpoint = Endpoint(path: path, method: .delete, body: body, extraHeaders: extraHeaders)
        return try await http.sendRaw(endpoint)
    }

    /// DELETE với raw `Data` body + decode response tự động.
    public func deleteRawData<T: Decodable>(
        path: String,
        body: Data,
        extraHeaders: [String: String] = [:],
        as type: T.Type
    ) async throws -> T {
        let endpoint = Endpoint(path: path, method: .delete, body: body, extraHeaders: extraHeaders)
        return try await http.send(endpoint, decode: T.self)
    }

    // MARK: - Upload (multipart/form-data)

    /// Generic multipart upload. Caller tự build các `MultipartPart`.
    ///
    /// SDK lo:
    /// - Build body với boundary
    /// - Set header `Content-Type: multipart/form-data; boundary=...`
    /// - Inject các header default (Authorization, X-App-Name, timestamp,...)
    /// - Tự retry theo `policy` cho lỗi transport/5xx
    /// - Báo progress qua `onProgress(fraction)` — `fraction` trong [0, 1]
    ///
    /// - Parameters:
    ///   - path: relative path so với `baseURL`
    ///   - parts: danh sách field text + file
    ///   - method: mặc định `.post`, có thể `.put`
    ///   - extraHeaders: header bổ sung
    ///   - policy: retry policy (mặc định 3 lần, exponential backoff)
    ///   - onProgress: callback nhận fraction upload [0,1]. Có thể gọi nhiều lần,
    ///     và sẽ reset về thấp khi retry. Gọi trên background queue — caller tự bridge UI.
    /// - Returns: response decoded thành `T`.
    public func uploadMultipart<T: Decodable>(
        path: String,
        parts: [MultipartPart],
        method: UploadMethod = .post,
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        as type: T.Type
    ) async throws -> T {
        let endpoint = makeMultipartEndpoint(path: path, parts: parts, method: method, extraHeaders: extraHeaders)
        let data = try await http.foregroundUpload(endpoint, policy: policy, onProgress: onProgress)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw QwenError.decodingFailed(underlying: error)
        }
    }

    /// Generic multipart upload — trả raw `Data`.
    public func uploadMultipartRaw(
        path: String,
        parts: [MultipartPart],
        method: UploadMethod = .post,
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let endpoint = makeMultipartEndpoint(path: path, parts: parts, method: method, extraHeaders: extraHeaders)
        return try await http.foregroundUpload(endpoint, policy: policy, onProgress: onProgress)
    }

    /// Helper: upload 1 ảnh (image/jpeg, image/png, ...) với retry + progress.
    public func uploadImage<T: Decodable>(
        path: String,
        imageData: Data,
        filename: String,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        as type: T.Type
    ) async throws -> T {
        let parts = buildImageParts(
            imageData: imageData,
            filename: filename,
            fieldName: fieldName,
            mimeType: mimeType,
            extraFields: extraFields
        )
        return try await uploadMultipart(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress, as: T.self
        )
    }

    /// Helper: upload ảnh — trả raw `Data`.
    public func uploadImageRaw(
        path: String,
        imageData: Data,
        filename: String,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let parts = buildImageParts(
            imageData: imageData,
            filename: filename,
            fieldName: fieldName,
            mimeType: mimeType,
            extraFields: extraFields
        )
        return try await uploadMultipartRaw(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress
        )
    }

    /// Helper: upload 1 file từ URL local (đọc data từ disk).
    public func uploadFile<T: Decodable>(
        path: String,
        fileURL: URL,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        as type: T.Type
    ) async throws -> T {
        let parts = try buildFileParts(
            fileURL: fileURL,
            fieldName: fieldName,
            mimeType: mimeType,
            extraFields: extraFields
        )
        return try await uploadMultipart(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress, as: T.self
        )
    }

    /// Helper: upload 1 file từ URL local — trả raw `Data`.
    public func uploadFileRaw(
        path: String,
        fileURL: URL,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let parts = try buildFileParts(
            fileURL: fileURL,
            fieldName: fieldName,
            mimeType: mimeType,
            extraFields: extraFields
        )
        return try await uploadMultipartRaw(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress
        )
    }

    // MARK: - Background upload (sống sót khi app suspended)

    /// Background upload generic multipart. Sống sót khi app vào background hoặc bị suspended.
    ///
    /// **Yêu cầu:** `QwenConfig.backgroundSessionIdentifier` phải được set khi tạo `QwenClient`.
    /// Nếu chưa set → throws `QwenError.backgroundSessionNotConfigured`.
    ///
    /// **Lưu ý hệ điều hành:**
    /// - Multipart body được ghi ra `tmp/` rồi submit qua `URLSessionConfiguration.background`.
    /// - Khi app suspended/terminated, iOS vẫn tiếp tục upload, relaunch app để deliver event.
    /// - Caller PHẢI wire `application(_:handleEventsForBackgroundURLSession:completionHandler:)`
    ///   trong AppDelegate, gọi `QwenClient.handleBackgroundEvents(identifier:completionHandler:)`.
    public func backgroundUploadMultipart<T: Decodable>(
        path: String,
        parts: [MultipartPart],
        method: UploadMethod = .post,
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        as type: T.Type
    ) async throws -> T {
        let endpoint = makeMultipartEndpoint(path: path, parts: parts, method: method, extraHeaders: extraHeaders)
        let data = try await http.backgroundUpload(endpoint, policy: policy, onProgress: onProgress)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw QwenError.decodingFailed(underlying: error)
        }
    }

    /// Background upload generic multipart — trả raw `Data`.
    public func backgroundUploadMultipartRaw(
        path: String,
        parts: [MultipartPart],
        method: UploadMethod = .post,
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let endpoint = makeMultipartEndpoint(path: path, parts: parts, method: method, extraHeaders: extraHeaders)
        return try await http.backgroundUpload(endpoint, policy: policy, onProgress: onProgress)
    }

    /// Background upload ảnh.
    public func backgroundUploadImage<T: Decodable>(
        path: String,
        imageData: Data,
        filename: String,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        as type: T.Type
    ) async throws -> T {
        let parts = buildImageParts(
            imageData: imageData, filename: filename, fieldName: fieldName,
            mimeType: mimeType, extraFields: extraFields
        )
        return try await backgroundUploadMultipart(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress, as: T.self
        )
    }

    /// Background upload ảnh — trả raw `Data`.
    public func backgroundUploadImageRaw(
        path: String,
        imageData: Data,
        filename: String,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let parts = buildImageParts(
            imageData: imageData, filename: filename, fieldName: fieldName,
            mimeType: mimeType, extraFields: extraFields
        )
        return try await backgroundUploadMultipartRaw(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress
        )
    }

    /// Background upload file từ disk.
    public func backgroundUploadFile<T: Decodable>(
        path: String,
        fileURL: URL,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        as type: T.Type
    ) async throws -> T {
        let parts = try buildFileParts(
            fileURL: fileURL, fieldName: fieldName,
            mimeType: mimeType, extraFields: extraFields
        )
        return try await backgroundUploadMultipart(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress, as: T.self
        )
    }

    /// Background upload file từ disk — trả raw `Data`.
    public func backgroundUploadFileRaw(
        path: String,
        fileURL: URL,
        fieldName: String = "file",
        mimeType: String? = nil,
        extraFields: [String: String] = [:],
        extraHeaders: [String: String] = [:],
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let parts = try buildFileParts(
            fileURL: fileURL, fieldName: fieldName,
            mimeType: mimeType, extraFields: extraFields
        )
        return try await backgroundUploadMultipartRaw(
            path: path, parts: parts, extraHeaders: extraHeaders,
            policy: policy, onProgress: onProgress
        )
    }

    // MARK: - AppDelegate hook

    /// Gọi từ `application(_:handleEventsForBackgroundURLSession:completionHandler:)`.
    ///
    /// ```swift
    /// func application(_ application: UIApplication,
    ///                  handleEventsForBackgroundURLSession identifier: String,
    ///                  completionHandler: @escaping () -> Void) {
    ///     qwenClient.handleBackgroundEvents(identifier: identifier, completionHandler: completionHandler)
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - identifier: identifier do hệ thống cung cấp (phải khớp `QwenConfig.backgroundSessionIdentifier`)
    ///   - completionHandler: handler do hệ thống cung cấp (SDK sẽ gọi khi events deliver xong)
    public func handleBackgroundEvents(
        identifier: String,
        completionHandler: @escaping @Sendable () -> Void
    ) {
        http.backgroundUploader?.handleBackgroundEvents(
            identifier: identifier,
            completionHandler: completionHandler
        )
    }

    /// HTTP method dùng được cho upload multipart. Public vì xuất hiện trong signature.
    public enum UploadMethod: Sendable {
        case post
        case put

        fileprivate var httpMethod: HTTPMethod {
            switch self {
            case .post: return .post
            case .put:  return .put
            }
        }
    }

    // MARK: - Internal helpers

    private func buildImageParts(
        imageData: Data,
        filename: String,
        fieldName: String,
        mimeType: String?,
        extraFields: [String: String]
    ) -> [MultipartPart] {
        let resolvedMime = mimeType ?? MimeTypeGuesser.mimeType(
            forPathExtension: (filename as NSString).pathExtension
        )
        var parts: [MultipartPart] = extraFields.map { .text(name: $0.key, value: $0.value) }
        parts.append(.file(name: fieldName, filename: filename, mimeType: resolvedMime, data: imageData))
        return parts
    }

    private func buildFileParts(
        fileURL: URL,
        fieldName: String,
        mimeType: String?,
        extraFields: [String: String]
    ) throws -> [MultipartPart] {
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw QwenError.encodingFailed(underlying: error)
        }
        let filename = fileURL.lastPathComponent
        let resolvedMime = mimeType ?? MimeTypeGuesser.mimeType(
            forPathExtension: fileURL.pathExtension
        )
        var parts: [MultipartPart] = extraFields.map { .text(name: $0.key, value: $0.value) }
        parts.append(.file(name: fieldName, filename: filename, mimeType: resolvedMime, data: data))
        return parts
    }

    private func makeJSONEndpoint<Body: Encodable>(
        path: String,
        method: HTTPMethod,
        body: Body,
        extraHeaders: [String: String]
    ) throws -> Endpoint {
        let data: Data
        do {
            data = try encoder.encode(body)
        } catch {
            throw QwenError.encodingFailed(underlying: error)
        }
        return Endpoint(path: path, method: method, body: data, extraHeaders: extraHeaders)
    }

    private func makeMultipartEndpoint(
        path: String,
        parts: [MultipartPart],
        method: UploadMethod,
        extraHeaders: [String: String]
    ) -> Endpoint {
        let form = MultipartFormData.build(parts: parts)
        var headers = extraHeaders
        // Override Content-Type để gắn boundary. Caller không nên tự set field này;
        // nếu set, vẫn bị overwrite vì boundary là động.
        headers["Content-Type"] = form.contentType
        return Endpoint(
            path: path,
            method: method.httpMethod,
            body: form.body,
            extraHeaders: headers
        )
    }

    private func makeChatEndpoint(
        request: ChatCompletionRequest,
        stream: Bool
    ) throws -> Endpoint {
        // Đảm bảo flag stream khớp
        let finalRequest = ChatCompletionRequest(
            model: request.model,
            messages: request.messages,
            temperature: request.temperature,
            topP: request.topP,
            maxTokens: request.maxTokens,
            stream: stream,
            stop: request.stop
        )
        let body: Data
        do {
            body = try encoder.encode(finalRequest)
        } catch {
            throw QwenError.encodingFailed(underlying: error)
        }
        return Endpoint(path: "chat/completions", method: .post, body: body)
    }
}
