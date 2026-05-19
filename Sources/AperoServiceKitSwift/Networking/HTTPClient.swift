import Foundation

/// Internal HTTP client. Không expose ra ngoài SDK.
/// User chỉ dùng `QwenClient` — toàn bộ networking ẩn sau.
final class HTTPClient: @unchecked Sendable {

    let config: QwenConfig
    let session: URLSession
    let timestampManager: TimestampManager?
    let backgroundUploader: BackgroundUploader?
    let foregroundUploader: ForegroundUploader

    init(config: QwenConfig) {
        self.config = config
        let session = URLSession(configuration: config.sessionConfiguration)
        self.session = session
        self.foregroundUploader = ForegroundUploader(
            sessionConfiguration: config.sessionConfiguration
        )
        if let tsConfig = config.timestampConfig {
            self.timestampManager = TimestampManager(
                config: tsConfig,
                baseURL: config.baseURL,
                session: session
            )
        } else {
            self.timestampManager = nil
        }
        if let bgId = config.backgroundSessionIdentifier {
            self.backgroundUploader = BackgroundUploader(
                config: config,
                identifier: bgId,
                timestampManager: timestampManager
            )
        } else {
            self.backgroundUploader = nil
        }
    }

    // MARK: - Background upload (với retry + progress)

    /// Submit upload qua background session. Sống sót khi app suspended.
    /// Tự retry theo `policy` cho lỗi transport/5xx.
    func backgroundUpload(
        _ endpoint: Endpoint,
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        guard let uploader = backgroundUploader else {
            throw QwenError.backgroundSessionNotConfigured
        }
        return try await Self.withRetry(policy: policy) {
            try await uploader.upload(endpoint: endpoint, onProgress: onProgress)
        }
    }

    // MARK: - Foreground upload (với retry + progress)

    /// Foreground upload có progress. Tự retry theo `policy`.
    /// Mỗi lần retry build lại request mới (refresh timestamp nếu cần).
    func foregroundUpload(
        _ endpoint: Endpoint,
        policy: RetryPolicy = .default,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        guard let body = endpoint.body else {
            throw QwenError.encodingFailed(
                underlying: NSError(domain: "QwenKit.Foreground", code: -1,
                                    userInfo: [NSLocalizedDescriptionKey: "Upload requires body"])
            )
        }
        return try await Self.withRetry(policy: policy) { [self] in
            // Build request mỗi attempt (timestamp có thể đã refresh)
            let request = try await buildRequest(endpoint, streaming: false, omitBody: true)
            return try await foregroundUploader.upload(
                request: request,
                body: body,
                onProgress: onProgress
            )
        }
    }

    // MARK: - Retry wrapper

    /// Chạy `operation`, retry theo `policy` cho các lỗi transient.
    /// Reset progress về 0 trước mỗi attempt là trách nhiệm của caller (nếu cần).
    static func withRetry<T>(
        policy: RetryPolicy,
        operation: @Sendable () async throws -> T
    ) async throws -> T {
        var attempt = 0
        while true {
            do {
                return try await operation()
            } catch {
                guard attempt < policy.maxRetries,
                      RetryPolicy.shouldRetry(error) else {
                    throw error
                }
                attempt += 1
                let delay = policy.delay(forAttempt: attempt)
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                // Nếu task bị cancel trong lúc ngủ → break
                if Task.isCancelled {
                    throw QwenError.cancelled
                }
            }
        }
    }

    // MARK: - Pre-warm

    /// Gọi 1 lần khi QwenClient init để fetch timestamp background.
    /// Không await — fire-and-forget. Caller nếu cần sync có thể tự await.
    func prewarmIfNeeded() async {
        await timestampManager?.prewarm()
    }

    // MARK: - Non-streaming request

    func send<T: Decodable>(_ endpoint: Endpoint, decode: T.Type) async throws -> T {
        let request = try await buildRequest(endpoint, streaming: false)
        do {
            let (data, response) = try await session.data(for: request)
            try Self.validate(response: response, data: data)
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                throw QwenError.decodingFailed(underlying: error)
            }
        } catch let error as QwenError {
            throw error
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw QwenError.cancelled
        } catch {
            throw QwenError.transport(underlying: error)
        }
    }

    // MARK: - Raw data request (no decode)

    func sendRaw(_ endpoint: Endpoint) async throws -> Data {
        let request = try await buildRequest(endpoint, streaming: false)
        do {
            let (data, response) = try await session.data(for: request)
            try Self.validate(response: response, data: data)
            return data
        } catch let error as QwenError {
            throw error
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw QwenError.cancelled
        } catch {
            throw QwenError.transport(underlying: error)
        }
    }

    // MARK: - Streaming request

    func bytes(for endpoint: Endpoint) async throws -> (URLSession.AsyncBytes, URLResponse) {
        let request = try await buildRequest(endpoint, streaming: true)
        do {
            let (bytes, response) = try await session.bytes(for: request)
            try Self.validate(response: response, data: nil)
            return (bytes, response)
        } catch let error as QwenError {
            throw error
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw QwenError.cancelled
        } catch {
            throw QwenError.transport(underlying: error)
        }
    }

    // MARK: - Request building (inject timestamp)

    private func buildRequest(
        _ endpoint: Endpoint,
        streaming: Bool,
        omitBody: Bool = false
    ) async throws -> URLRequest {
        let timestamp = await timestampManager?.currentTimestamp()
        let target: Endpoint
        if omitBody {
            target = Endpoint(
                path: endpoint.path,
                method: endpoint.method,
                body: nil,
                extraHeaders: endpoint.extraHeaders
            )
        } else {
            target = endpoint
        }
        return try target.makeRequest(
            config: config,
            streaming: streaming,
            timestamp: timestamp
        )
    }

    // MARK: - Validation

    static func validate(response: URLResponse, data: Data?) throws {
        guard let http = response as? HTTPURLResponse else {
            throw QwenError.unknown(message: "Response is not HTTPURLResponse")
        }
        guard (200..<300).contains(http.statusCode) else {
            let bodyStr = data.flatMap { String(data: $0, encoding: .utf8) }
            throw QwenError.server(statusCode: http.statusCode, body: bodyStr)
        }
    }
}
