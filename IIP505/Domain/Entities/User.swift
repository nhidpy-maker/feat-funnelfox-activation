import Foundation

public nonisolated struct User: Identifiable, Equatable, Sendable {
    public let id: Int
    public let name: String
    public let email: String
    public let phone: String

    public init(id: Int, name: String, email: String, phone: String) {
        self.id = id
        self.name = name
        self.email = email
        self.phone = phone
    }
}
