import Foundation
// MARK: - Product

nonisolated struct ProductDTO: Decodable, Sendable {
    let id: Int
    let title: String
    let description: String
    let category: String
    let price: Double
    let discountPercentage: Double
    let rating: Double
    let stock: Int
    let brand: String?
    let images: [String]
    let thumbnail: String

    func toDomain() -> Product {
        Product(
            id: id,
            title: title,
            description: description,
            category: category,
            price: price,
            discountPercentage: discountPercentage,
            rating: rating,
            stock: stock,
            brand: brand ?? "",
            images: images,
            thumbnail: thumbnail
        )
    }
}

// MARK: - API Response Wrapper

nonisolated struct ProductListResponseDTO: Decodable, Sendable {
    let products: [ProductDTO]
    let total: Int
    let skip: Int
    let limit: Int
}
