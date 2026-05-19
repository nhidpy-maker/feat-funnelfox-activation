import Foundation

/// Foreground upload có progress callback.
///
/// Khác `URLSession.upload(for:fromFile:)` async (không expose progress),
/// class này dùng delegate-based session để track `didSendBodyData`
/// và resume continuation khi task hoàn tất.
///
/// **Không** sống sót khi app suspended — đó là việc của `BackgroundUploader`.
final class ForegroundUploader: NSObject, @unchecked Sendable {

    private var session: URLSession!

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

    init(sessionConfiguration: URLSessionConfiguration) {
        super.init()
        self.session = URLSession(configuration: sessionConfiguration, delegate: self, delegateQueue: nil)
    }

    /// Submit upload với optional progress callback.
    func upload(
        request: URLRequest,
        body: Data,
        onProgress: (@Sendable (Double) -> Void)?
    ) async throws -> Data {
        // Ghi body ra tmp file rồi uploadTask(fromFile:) để URLSession track byte chính xác.
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("qwenkit-fg-\(UUID().uuidString).tmp")
        do {
            try body.write(to: tempURL, options: .atomic)
        } catch {
            throw QwenError.encodingFailed(underlying: error)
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
}

// MARK: - URLSessionDataDelegate

extension ForegroundUploader: URLSessionDataDelegate {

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

extension ForegroundUploader: URLSessionTaskDelegate {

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
                throwing: QwenError.unknown(message: "Foreground upload finished without response")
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
