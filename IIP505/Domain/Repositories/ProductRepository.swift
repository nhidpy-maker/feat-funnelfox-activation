//
//  ProductRepository.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

public protocol ProductRepository {
    func fetchProducts(limit: Int, skip: Int) async throws ->  [Product]
}


