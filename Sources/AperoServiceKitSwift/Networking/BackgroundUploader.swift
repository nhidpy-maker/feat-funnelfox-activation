import Foundation

/// Quản lý 1 background `URLSession` cho upload sống sót khi app suspended.
///
/// Ràng buộc của `URLSessionConfiguration.background`:
/// - Chỉ dùng được `uploadTask(with:fromFile:)` — body **phải** ghi ra disk trước.
/// - Không hỗ trợ `data(for:)` hay async/await trực tiếp; phải qua delegate.
/// - Hệ thống có thể relaunch app để deliver delegate event. Caller phải wire
///   `application(_:handleEventsForBackgroundURLSession:completionHandler:)`.
///
/// Class này:
/// - Build multipart body, ghi ra `tmp/`
/// - Submit `uploadTask`
/// - Lưu continuation theo `task.taskIdentifier`
/// - Delegate callback resume continuation với `Data` (hoặc throw)
final class BackgroundUploader: NSObject, @unchecked Sendable {

    private let config: QwenConfig
    private let timestampManager: TimestampManager?
    private let identifier: String
    private lazy var session: URLSession = {
        let sessionConfig = URLSessionConfiguration.background(withIdentifier: identifier)
        sessionConfig.sessionSendsLaunchEvents = true
        sessionConfig.isDiscretionary = false
        return URLSession(configuration: sessionConfig, delegate: self, delegateQueue: nil)
    }()

    /// State per-task. Lock bằng `lock`.
    private final class TaskState {
        var buffer: Data = Data()
        var response: URLResponse?
        let continuation: CheckedContinuation<Data, Error>
        let tempFileURL: URL
        let onProgress: (@Sendable (Double) -> Void)?
        init(
            continuation: CheckedContinuation<Data, Error>,
            tempFileURL: URL,
            onProgress: (@Sendable (Double) -> Void)?
        ) {
            self.continuation = continuation
            self.tempFileURL = tempFileURL
            self.onProgress = onProgress
        }
    }

    private let lock = NSLock()
    private var states: [Int: TaskState] = [:]

    /// Caller-supplied completion handler từ AppDelegate
    /// `application(_:handleEventsForBackgroundURLSession:completionHandler:)`.
    private var systemCompletionHandler: (@Sendable () -> Void)?

    init(config: QwenConfig, identifier: String, timestampManager: TimestampManager?) {
        self.config = config
        self.identifier = identifier
        self.timestampManager = timestampManager
        super.init()
        _ = session // force lazy init để delegate callback kích hoạt ngay
    }

    // MARK: - Public entry (internal to SDK)

    /// Submit 1 upload task. Trả về raw `Data` response sau khi task hoàn tất.
    func upload(
        endpoint: Endpoint,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        guard let body = endpoint.body else {
            throw QwenError.encodingFailed(
                underlying: NSError(domain: "QwenKit.Background", code: -1,
                                    userInfo: [NSLocalizedDescriptionKey: "Background upload requires body"])
            )
        }
        // Ghi body ra tmp file (background session yêu cầu)
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("qwenkit-bg-\(UUID().uuidString).tmp")
        do {
            try body.write(to: tempURL, options: .atomic)
        } catch {
            throw QwenError.encodingFailed(underlying: error)
        }

        let timestamp = await timestampManager?.currentTimestamp()
        var request: URLRequest
        do {
            // Build request KHÔNG kèm body (background uploadTask đọc từ file)
            let endpointNoBody = Endpoint(
                path: endpoint.path,
                method: endpoint.method,
                body: nil,
                extraHeaders: endpoint.extraHeaders
            )
            request = try endpointNoBody.makeRequest(
                config: config,
                streaming: false,
                timestamp: timestamp
            )
        } catch {
            try? FileManager.default.removeItem(at: tempURL)
            throw error
        }

        return try await withCheckedThrowingContinuation { continuation in
            let task = session.uploadTask(with: request, fromFile: tempURL)
            let state = TaskState(
                continuation: continuation,
                tempFileURL: tempURL,
                onProgress: onProgress
            )
            lock.lock()
            states[task.taskIdentifier] = state
            lock.unlock()
            task.resume()
        }
    }

    // MARK: - AppDelegate hook

    /// Caller gọi từ `application(_:handleEventsForBackgroundURLSession:completionHandler:)`.
    /// `identifier` phải khớp `QwenConfig.backgroundSessionIdentifier`.
    func handleBackgroundEvents(identifier: String, completionHandler: @escaping @Sendable () -> Void) {
        guard identifier == self.identifier else {
            // Identifier không khớp → SDK không quản lý session này, đừng tiêu thụ handler.
            return
        }
        lock.lock()
        systemCompletionHandler = completionHandler
        lock.unlock()
        _ = session // bảo đảm session khôi phục delegate
    }
}

// MARK: - URLSessionDataDelegate (nhận response body chunks)

extension BackgroundUploader: URLSessionDataDelegate {

    func urlSession(_ session: URLSession,
                    dataTask: URLSessionDataTask,
                    didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        lock.lock()
        states[dataTask.taskIdentifier]?.response = response
        lock.unlock()
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession,
                    dataTask: URLSessionDataTask,
                    didReceive data: Data) {
        lock.lock()
        states[dataTask.taskIdentifier]?.buffer.append(data)
        lock.unlock()
    }
}

// MARK: - URLSessionTaskDelegate (progress + completion)

extension BackgroundUploader: URLSessionTaskDelegate {

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didSendBodyData bytesSent: Int64,
                    totalBytesSent: Int64,
                    totalBytesExpectedToSend: Int64) {
        guard totalBytesExpectedToSend > 0 else { return }
        lock.lock()
        let onProgress = states[task.taskIdentifier]?.onProgress
        lock.unlock()
        guard let onProgress else { return }
        let fraction = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
        onProgress(min(max(fraction, 0), 1))
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didCompleteWithError error: Error?) {
        lock.lock()
        let state = states.removeValue(forKey: task.taskIdentifier)
        lock.unlock()

        guard let state else { return }
        try? FileManager.default.removeItem(at: state.tempFileURL)

        if let urlError = error as? URLError, urlError.code == .cancelled {
            state.continuation.resume(throwing: QwenError.cancelled)
            return
        }
        if let error {
            state.continuation.resume(throwing: QwenError.transport(underlying: error))
            return
        }
        guard let response = state.response else {
            state.continuation.resume(
                throwing: QwenError.unknown(message: "Background upload finished without response")
            )
            return
        }
        do {
            try HTTPClient.validate(response: response, data: state.buffer)
            state.continuation.resume(returning: state.buffer)
        } catch {
            state.continuation.resume(throwing: error)
        }
    }
}

// MARK: - Session-level delegate (background relaunch)

extension BackgroundUploader: URLSessionDelegate {

    /// Gọi khi tất cả background event đã được deliver. Đây là lúc invoke system completion handler.
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        lock.lock()
        let handler = systemCompletionHandler
        systemCompletionHandler = nil
        lock.unlock()
        DispatchQueue.main.async {
            handler?()
        }
    }
}
