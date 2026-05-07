//
//  Product.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

public nonisolated struct Product: Identifiable, Equatable, Sendable{
    public let id: Int
    public let title: String
    public let description: String
    public let category: String
    public let price: Double
    public let discountPercentage: Double
    public let rating: Double
    public let stock: Int
    public let brand: String
    public let images: [String]
    public let thumbnail: String
    
    public init (
        id: Int,
        title: String,
        description: String,
        category: String,
        price: Double,
        discountPercentage: Double,
        rating: Double,
        stock: Int,
        brand: String,
        images: [String],
        thumbnail: String
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.price = price
        self.discountPercentage = discountPercentage
        self.rating = rating
        self.stock = stock
        self.brand = brand
        self.images = images
        self.thumbnail = thumbnail
    }
    

    
    
}
