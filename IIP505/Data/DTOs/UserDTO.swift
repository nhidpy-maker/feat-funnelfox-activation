import Foundation

nonisolated struct UserDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let email: String
    let phone: String

    func toDomain() -> User {
        User(id: id, name: name, email: email, phone: phone)
    }
}
