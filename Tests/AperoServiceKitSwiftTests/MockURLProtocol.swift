import Foundation

/// Mock URLProtocol cho phép test inject response per-request.
/// Sử dụng:
/// ```swift
/// MockURLProtocol.responder = { request in
///     return (HTTPURLResponse(...), bodyData)
/// }
/// let cfg = URLSessionConfiguration.ephemeral
/// cfg.protocolClasses = [MockURLProtocol.self]
/// let apeConfig = ApeConfig(..., sessionConfiguration: cfg)
/// ```
final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    /// Closure tạo response cho từng request.
    /// Throw từ closure để giả lập network error.
    nonisolated(unsafe) static var responder: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data?))?

    /// Lưu lại các request đã đi qua mock — phục vụ assert trong test.
    nonisolated(unsafe) static var requests: [URLRequest] = []

    static func reset() {
        responder = nil
        requests = []
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.requests.append(request)
        do {
            guard let responder = Self.responder else {
                throw NSError(domain: "MockURLProtocol", code: -1,
                              userInfo: [NSLocalizedDescriptionKey: "No responder set"])
            }
            let (response, data) = try responder(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            if let data {
                client?.urlProtocol(self, didLoad: data)
            }
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

/// Helper build `URLSessionConfiguration` với MockURLProtocol đăng ký sẵn.
func makeMockSessionConfig() -> URLSessionConfiguration {
    let cfg = URLSessionConfiguration.ephemeral
    cfg.protocolClasses = [MockURLProtocol.self]
    return cfg
}
