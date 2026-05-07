import Foundation

public protocol UseCase: Sendable {
    associatedtype Input: Sendable
    associatedtype Output: Sendable

    func execute(_ input: Input) async throws -> Output
    
}

public extension UseCase where Input == Void {
    func execute() async throws -> Output {
        try await execute(())
    }
}
