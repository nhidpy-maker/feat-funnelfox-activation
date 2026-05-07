//
//  GetProductUseCase.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

public struct GetProductUseCase: UseCase {
    public struct Input: Sendable {
        public let limit: Int
        public let skip: Int
        
        public init(limit: Int, skip: Int) {
            self.limit = limit
            self.skip = skip
        }
    }
    public typealias Output = [Product]
    
    let repository: ProductRepository
    
    public init(repository: ProductRepository) {
        self.repository = repository
    }
    
    public func execute(_ input: Input) async throws -> Output {
        try await repository.fetchProducts(limit: input.limit, skip: input.skip)
    }
}
