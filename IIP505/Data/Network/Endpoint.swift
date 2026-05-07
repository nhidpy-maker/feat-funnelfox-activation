import Foundation

public protocol Endpoint: Sendable {
    nonisolated var path: String { get }
    nonisolated var method: HTTPMethod { get }
    nonisolated var headers: [String: String] { get }
    nonisolated var queryItems: [URLQueryItem] { get }
    nonisolated var body: Data? { get }
}

public extension Endpoint {
    nonisolated var headers: [String: String] { [:] }
    nonisolated var queryItems: [URLQueryItem] { [] }
    nonisolated var body: Data? { nil }
}

public nonisolated struct APIEndpoint: Endpoint {
    public let path: String
    public let method: HTTPMethod
    public let headers: [String: String]
    public let queryItems: [URLQueryItem]
    public let body: Data?

    public init(
        path: String,
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        queryItems: [URLQueryItem] = [],
        body: Data? = nil
    ) {
        self.path = path
        self.method = method
        self.headers = headers
        self.queryItems = queryItems
        self.body = body
    }
}

// MARK: - Explanation
//
// 1. Endpoint protocol: Đặt ra "hợp đồng" cho mọi API endpoint.
//    Mỗi endpoint phải khai báo đường dẫn, phương thức HTTP, headers, query params và body.
//
// 2. Extension: Cung cấp giá trị mặc định (headers rỗng, queryItems rỗng, body nil)
//    để khi tạo endpoint chỉ cần truyền path và method.
//
// 3. APIEndpoint struct: Implementation cụ thể của protocol Endpoint.
//    Được đánh dấu Sendable để an toàn trong môi trường Swift Concurrency.
//
//  Ví dụ sử dụng:
//    let userEndpoint = APIEndpoint(path: "/users/1", method: .get)
//    let createEndpoint = APIEndpoint(path: "/users", method: .post, body: jsonData)
//
//  Mục đích: Tách riêng network layer, giúp business logic chỉ phụ thuộc vào protocol,
//  dễ thay đổi HTTP client (URLSession, Alamofire...) và dễ viết unit test.

