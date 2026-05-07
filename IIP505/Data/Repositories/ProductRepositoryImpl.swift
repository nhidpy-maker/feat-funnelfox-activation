//
//  ProductRepositoryImpl.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

nonisolated struct ProductRepositoryImpl: ProductRepository {

    private let remoteDataSource: ProductRemoteDataSource
    
    init(remoteDataSource: ProductRemoteDataSource) {
        self.remoteDataSource = remoteDataSource
    }
    
    func fetchProducts(limit: Int, skip: Int) async throws -> [Product] {
        let dtos = try await remoteDataSource.fetchProducts(limit: limit, skip: skip)
        return dtos.map{$0.toDomain()}
    }
}
