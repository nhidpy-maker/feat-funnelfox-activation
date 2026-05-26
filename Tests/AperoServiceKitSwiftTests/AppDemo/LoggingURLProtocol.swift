import Foundation

/// URLProtocol "trong suốt": chặn mỗi request, forward về URLSession thật,
/// đồng thời log raw method/url/headers/body và response (status/headers/body)
/// vào `FlowLogger.shared`.
///
/// Hỗ trợ cả SSE: response body được buffer dần qua delegate `didReceive data`
/// và flush ra log khi `didCompleteWithError` được gọi.
///
/// Cách dùng:
/// ```swift
/// FlowLoggingURLProtocol.logger = FlowLogger(fileURL: ...)
/// let cfg = URLSessionConfiguration.ephemeral
/// cfg.protocolClasses = [FlowLoggingURLProtocol.self]
/// let apeCfg = ApeConfig(..., sessionConfiguration: cfg)
/// ```
final class FlowLoggingURLProtocol: URLProtocol, @unchecked Sendable {

    nonisolated(unsafe) static var logger: FlowLogger?

    private static let handledKey = "FlowLoggingURLProtocol.handled"

    private var forwardSession: URLSession?
    private var forwardTask: URLSessionTask?
    private var responseHTTP: HTTPURLResponse?
    private var responseBuffer = Data()
    private var startedAt: Date?

    override class func canInit(with request: URLRequest) -> Bool {
        if URLProtocol.property(forKey: Self.handledKey, in: request) != nil {
            return false
        }
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        startedAt = Date()
        guard let mutable = (self.request as NSURLRequest).mutableCopy() as? NSMutableURLRequest else {
            client?.urlProtocol(self, didFailWithError: NSError(
                domain: "FlowLoggingURLProtocol", code: -1,
                userInfo: [NSLocalizedDescriptionKey: "mutableCopy failed"]
            ))
            return
        }
        URLProtocol.setProperty(true, forKey: Self.handledKey, in: mutable)

        // Forward bằng 1 URLSession riêng KHÔNG đăng ký protocol này → không recurse.
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 300
        cfg.timeoutIntervalForResource = 600
        // Không set protocolClasses → mặc định, ko inject Self.
        let delegate = ForwardDelegate(parent: self)
        let session = URLSession(configuration: cfg, delegate: delegate, delegateQueue: nil)
        self.forwardSession = session
        let task = session.dataTask(with: mutable as URLRequest)
        self.forwardTask = task
        task.resume()
    }

    override func stopLoading() {
        forwardTask?.cancel()
        forwardSession?.invalidateAndCancel()
        forwardTask = nil
        forwardSession = nil
    }

    // MARK: - Delegate callbacks

    fileprivate func didReceiveResponse(_ response: URLResponse, completion: @escaping (URLSession.ResponseDisposition) -> Void) {
        if let http = response as? HTTPURLResponse {
            self.responseHTTP = http
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        completion(.allow)
    }

    fileprivate func didReceiveData(_ data: Data) {
        responseBuffer.append(data)
        client?.urlProtocol(self, didLoad: data)
    }

    fileprivate func didComplete(error: Error?) {
        let endedAt = Date()
        let duration = startedAt.map { Int(endedAt.timeIntervalSince($0) * 1000) }
        let req = self.request
        let url = req.url ?? URL(string: "about:blank")!
        let method = req.httpMethod ?? "GET"
        let reqHeaders = req.allHTTPHeaderFields ?? [:]
        let reqBody = req.httpBody ?? readStream(req.httpBodyStream)
        let label = APILabel.of(method: method, url: url)

        Self.logger?.logSection(
            apiLabel: label,
            method: method,
            url: url.absoluteString,
            requestHeaders: reqHeaders,
            requestBody: reqBody,
            responseStatus: responseHTTP?.statusCode,
            responseHeaders: stringifyHeaders(responseHTTP?.allHeaderFields),
            responseBody: responseBuffer,
            responseError: error.map { "\($0)" },
            durationMs: duration
        )

        if let error {
            client?.urlProtocol(self, didFailWithError: error)
        } else {
            client?.urlProtocolDidFinishLoading(self)
        }

        forwardSession?.finishTasksAndInvalidate()
        forwardSession = nil
        forwardTask = nil
    }

    // MARK: - Helpers

    private func readStream(_ stream: InputStream?) -> Data? {
        guard let stream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufSize = 4096
        var buf = [UInt8](repeating: 0, count: bufSize)
        while stream.hasBytesAvailable {
            let read = stream.read(&buf, maxLength: bufSize)
            if read > 0 {
                data.append(buf, count: read)
            } else {
                break
            }
        }
        return data.isEmpty ? nil : data
    }

    private func stringifyHeaders(_ raw: [AnyHashable: Any]?) -> [String: String] {
        guard let raw else { return [:] }
        var out: [String: String] = [:]
        for (k, v) in raw {
            let key = "\(k)"
            out[key] = "\(v)"
        }
        return out
    }
}

private final class ForwardDelegate: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    weak var parent: FlowLoggingURLProtocol?
    init(parent: FlowLoggingURLProtocol) { self.parent = parent }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        parent?.didReceiveResponse(response, completion: completionHandler)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        parent?.didReceiveData(data)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        parent?.didComplete(error: error)
    }
}
