import Foundation

/// Internal HTTP client. Không expose ra ngoài SDK.
/// User chỉ dùng `ApeClient` — toàn bộ networking ẩn sau.
final class HTTPClient: @unchecked Sendable {

    let config: ApeConfig
    let session: URLSession
    let timestampManager: TimestampManager?
    let backgroundUploader: BackgroundUploader?
    let foregroundUploader: ForegroundUploader
    let logger: NetworkLogger

    init(config: ApeConfig) {
        self.config = config
        self.logger = NetworkLogger(
            isEnabled: config.isNetworkLoggingEnabled ?? NetworkLogger.defaultEnabled
        )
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
            throw ApeError.backgroundSessionNotConfigured
        }
        return try await Self.withRetry(policy: policy, logger: logger) { [self] in
            let id = NetworkLogger.nextID()
            let url = config.baseURL.appendingPathComponent(endpoint.path).absoluteString
            logger.logUploadStart(id: id, method: endpoint.method.rawValue, url: url, bytes: endpoint.body?.count ?? 0)
            let started = Date()
            do {
                let data = try await uploader.upload(endpoint: endpoint, onProgress: onProgress)
                logger.logUploadResult(id: id, response: nil, bytesSent: endpoint.body?.count ?? 0, elapsed: Date().timeIntervalSince(started))
                return data
            } catch {
                logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
                throw error
            }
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
            throw ApeError.encodingFailed(
                underlying: NSError(domain: "ApeKit.Foreground", code: -1,
                                    userInfo: [NSLocalizedDescriptionKey: "Upload requires body"])
            )
        }
        return try await withTimestampRetry { [self] in
            try await withAuth401Retry { [self] in
                try await Self.withRetry(policy: policy, logger: logger) { [self] in
                    // Build request mỗi attempt (timestamp + accessToken có thể đã refresh)
                    let request = try await buildRequest(endpoint, streaming: false, omitBody: true)
                    let id = NetworkLogger.nextID()
                    logger.logRequest(id: id, request: request, body: Data("<\(body.count) bytes upload body>".utf8))
                    let started = Date()
                    do {
                        let data = try await foregroundUploader.upload(
                            request: request,
                            body: body,
                            onProgress: onProgress
                        )
                        logger.logUploadResult(id: id, response: nil, bytesSent: body.count, elapsed: Date().timeIntervalSince(started))
                        return data
                    } catch {
                        logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
                        throw error
                    }
                }
            }
        }
    }

    // MARK: - Retry wrapper (transport + 5xx)

    /// Chạy `operation`, retry theo `policy` cho các lỗi transient.
    /// Reset progress về 0 trước mỗi attempt là trách nhiệm của caller (nếu cần).
    static func withRetry<T>(
        policy: RetryPolicy,
        logger: NetworkLogger? = nil,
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
                logger?.logRetry(attempt: attempt, delay: delay, error: error)
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                // Nếu task bị cancel trong lúc ngủ → break
                if Task.isCancelled {
                    throw ApeError.cancelled
                }
            }
        }
    }

    // MARK: - Timestamp-retry-on-ERR05 wrapper

    /// Bọc `operation`. Nếu throw `.api(_, "ERR05", ...)` (signature expired do clock drift),
    /// gọi `timestampManager.refresh()` rồi retry **đúng 1 lần**. Nếu không có
    /// `timestampManager` → bubble nguyên error.
    private func withTimestampRetry<T>(
        operation: () async throws -> T
    ) async throws -> T {
        do {
            return try await operation()
        } catch let error as ApeError {
            guard case .api(_, let errorCode, _, _) = error,
                  errorCode == ApeErrorCode.ERR05.rawValue,
                  let mgr = timestampManager else {
                throw error
            }
            logger.logTimestampRefresh()
            await mgr.refresh()
            return try await operation()
        }
    }

    // MARK: - Auth-retry-on-401 wrapper

    /// Bọc `operation`. Nếu lần đầu throw `.api(401, "ERR108", ...)` và
    /// `config.tokenRefresher != nil`, gọi refresher, update tokenStore rồi retry **đúng 1 lần**.
    /// Mọi `.api/.unauthorized` khác bubble up.
    private func withAuth401Retry<T>(
        operation: () async throws -> T
    ) async throws -> T {
        do {
            return try await operation()
        } catch let error as ApeError {
            guard case .api(let status, let errorCode, _, _) = error,
                  status == 401,
                  errorCode == ApeErrorCode.ERR108.rawValue,
                  let refresher = config.tokenRefresher,
                  let currentRefresh = await config.tokenStore.refreshToken else {
                throw error
            }
            // Gọi refresher (lỗi từ closure được bubble nguyên si)
            logger.logTokenRefresh()
            let newTokens = try await refresher(currentRefresh)
            await config.tokenStore.update(
                access: newTokens.accessToken,
                refresh: newTokens.refreshToken
            )
            // Retry đúng 1 lần
            return try await operation()
        }
    }

    // MARK: - Pre-warm

    /// Gọi 1 lần khi ApeClient init để fetch timestamp background.
    /// Không await — fire-and-forget. Caller nếu cần sync có thể tự await.
    func prewarmIfNeeded() async {
        await timestampManager?.prewarm()
    }

    // MARK: - Non-streaming request (envelope unwrap)

    /// Decode response qua `ApeEnvelope<T>` rồi trả `data`. Throw `.decodingFailed`
    /// nếu envelope.data nil ở status 2xx.
    func sendUnwrapped<T: Decodable>(
        _ endpoint: Endpoint,
        decode: T.Type
    ) async throws -> T {
        try await withTimestampRetry { [self] in
            try await withAuth401Retry { [self] in
                try await sendUnwrappedNoAuthRetry(endpoint, decode: T.self)
            }
        }
    }

    /// Internal: như `sendUnwrapped` nhưng KHÔNG wrap `withAuth401Retry`.
    /// Dùng cho `AuthService.login` / `AuthService.refresh` — tránh recursion
    /// (nếu `tokenRefresher` của caller gọi `AuthService.refresh` thì sẽ vòng).
    func sendUnwrappedNoAuthRetry<T: Decodable>(
        _ endpoint: Endpoint,
        decode: T.Type
    ) async throws -> T {
        let envelope: ApeEnvelope<T> = try await sendRawDecoded(endpoint)
        guard let data = envelope.data else {
            throw ApeError.decodingFailed(
                underlying: NSError(
                    domain: "ApeKit.Envelope",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Envelope.data is nil at 2xx response"]
                )
            )
        }
        return data
    }

    // MARK: - Non-streaming request

    /// Decode response thẳng (không qua envelope). Dùng cho endpoint không follow schema chuẩn,
    /// vd: presigned URL response chứa raw cho 3rd-party.
    func send<T: Decodable>(_ endpoint: Endpoint, decode: T.Type) async throws -> T {
        try await withTimestampRetry { [self] in
            try await withAuth401Retry { [self] in
                try await sendRawDecoded(endpoint)
            }
        }
    }

    /// Internal: 1 lần fire request + decode T (không qua envelope, không có auth retry).
    private func sendRawDecoded<T: Decodable>(_ endpoint: Endpoint) async throws -> T {
        let (data, _) = try await performData(endpoint)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw ApeError.decodingFailed(underlying: error)
        }
    }

    // MARK: - Raw data request (no decode)

    func sendRaw(_ endpoint: Endpoint) async throws -> Data {
        try await withTimestampRetry { [self] in
            try await withAuth401Retry { [self] in
                let (data, _) = try await performData(endpoint)
                return data
            }
        }
    }

    // MARK: - Data execution (build + log + send + validate)

    /// Build request, fire `session.data(for:)`, validate, đồng thời log
    /// request/response/error qua `logger`. Map lỗi sang `ApeError` như luồng cũ.
    private func performData(_ endpoint: Endpoint) async throws -> (Data, URLResponse) {
        let request = try await buildRequest(endpoint, streaming: false)
        let id = NetworkLogger.nextID()
        logger.logRequest(id: id, request: request)
        let started = Date()
        do {
            let (data, response) = try await session.data(for: request)
            let elapsed = Date().timeIntervalSince(started)
            logger.logResponse(id: id, response: response, data: data, elapsed: elapsed)
            try Self.validate(response: response, data: data)
            return (data, response)
        } catch let error as ApeError {
            logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
            throw error
        } catch let urlError as URLError where urlError.code == .cancelled {
            logger.logError(id: id, error: ApeError.cancelled, elapsed: Date().timeIntervalSince(started))
            throw ApeError.cancelled
        } catch {
            logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
            throw ApeError.transport(underlying: error)
        }
    }

    // MARK: - Streaming request

    /// Mở SSE stream. Auth-retry chỉ áp cho lỗi *trước khi* stream mở (validate 401).
    /// Sau khi byte đầu tiên về, stream tự sống/chết — caller chịu.
    func bytes(for endpoint: Endpoint) async throws -> (URLSession.AsyncBytes, URLResponse) {
        try await withTimestampRetry { [self] in
            try await withAuth401Retry { [self] in
                let request = try await buildRequest(endpoint, streaming: true)
                let id = NetworkLogger.nextID()
                logger.logRequest(id: id, request: request)
                let started = Date()
                do {
                    let (bytes, response) = try await session.bytes(for: request)
                    let elapsed = Date().timeIntervalSince(started)
                    logger.logStreamOpen(id: id, response: response, elapsed: elapsed)
                    try Self.validate(response: response, data: nil)
                    return (bytes, response)
                } catch let error as ApeError {
                    logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
                    throw error
                } catch let urlError as URLError where urlError.code == .cancelled {
                    logger.logError(id: id, error: ApeError.cancelled, elapsed: Date().timeIntervalSince(started))
                    throw ApeError.cancelled
                } catch {
                    logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
                    throw ApeError.transport(underlying: error)
                }
            }
        }
    }

    // MARK: - Absolute URL PUT (presigned upload)

    /// PUT raw binary lên 1 URL tuyệt đối (vd: AWS S3 presigned URL).
    /// **Bypass** `Endpoint.makeRequest` + `buildHeaders` — presigned URL đã chứa
    /// auth trong query string; SDK không inject Authorization/App-name/timestamp/signature.
    func putAbsolute(
        url: URL,
        body: Data,
        contentType: String,
        onProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: config.timeoutInterval
        )
        request.httpMethod = "PUT"
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        let id = NetworkLogger.nextID()
        logger.logUploadStart(id: id, method: "PUT", url: url.absoluteString, bytes: body.count)
        let started = Date()
        do {
            let data = try await foregroundUploader.upload(
                request: request,
                body: body,
                onProgress: onProgress
            )
            logger.logUploadResult(id: id, response: nil, bytesSent: body.count, elapsed: Date().timeIntervalSince(started))
            return data
        } catch {
            logger.logError(id: id, error: error, elapsed: Date().timeIntervalSince(started))
            throw error
        }
    }

    // MARK: - Request building (inject timestamp + access token snapshot)

    private func buildRequest(
        _ endpoint: Endpoint,
        streaming: Bool,
        omitBody: Bool = false
    ) async throws -> URLRequest {
        let timestamp = await timestampManager?.currentTimestamp()
        let accessToken = await config.tokenStore.accessToken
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
            timestamp: timestamp,
            accessToken: accessToken
        )
    }

    // MARK: - Validation

    /// Map response sang `ApeError`:
    /// - 2xx → ok.
    /// - non-2xx + body decode được `ApeErrorEnvelope.errorCode`:
    ///   - `ERR15` / `ERR109` → `.unauthorized(errorCode:)`.
    ///   - khác → `.api(statusCode:, errorCode:, message:, correlationId:)`.
    /// - non-2xx + không decode được → `.server(statusCode:, body:)` (giữ luồng cũ).
    static func validate(response: URLResponse, data: Data?) throws {
        guard let http = response as? HTTPURLResponse else {
            throw ApeError.unknown(message: "Response is not HTTPURLResponse")
        }
        guard (200..<300).contains(http.statusCode) else {
            let bodyStr = data.flatMap { String(data: $0, encoding: .utf8) }
            if let data,
               let envelope = try? JSONDecoder().decode(ApeErrorEnvelope.self, from: data),
               let code = envelope.errorCode, !code.isEmpty {
                if code == ApeErrorCode.ERR15.rawValue
                    || code == ApeErrorCode.ERR109.rawValue {
                    throw ApeError.unauthorized(errorCode: code)
                }
                throw ApeError.api(
                    statusCode: http.statusCode,
                    errorCode: code,
                    message: envelope.message,
                    correlationId: envelope.correlationId
                )
            }
            throw ApeError.server(statusCode: http.statusCode, body: bodyStr)
        }
    }
}
