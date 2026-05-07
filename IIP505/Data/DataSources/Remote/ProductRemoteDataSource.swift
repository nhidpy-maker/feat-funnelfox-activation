//
//  ProductRemoteDataSource.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import Foundation

protocol ProductRemoteDataSource: Sendable {
    func fetchProducts(limit: Int, skip: Int) async throws -> [ProductDTO]
}

nonisolated struct ProductRemoteDataSourceImplementation: ProductRemoteDataSource {
    private let apiClient: any APIClientProtocol
    
    init(apiClient: any APIClientProtocol) {
        
        self.apiClient = apiClient
    }
    
    func fetchProducts(limit: Int, skip: Int) async throws -> [ProductDTO] {
        let limit = URLQueryItem(name: "limit", value: "\(limit)")
        let skip = URLQueryItem(name: "skip", value: "\(skip)")
        let endpoint = APIEndpoint.init(path: "products", method: .get, queryItems: [limit, skip])
        let response: ProductListResponseDTO = try await apiClient.request(endpoint)
        return response.products
    }
    
}
