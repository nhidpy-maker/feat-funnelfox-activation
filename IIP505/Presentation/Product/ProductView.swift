//
//  ProductView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import SwiftUI

struct ProductView: View {
    @State private var viewModel: ProductViewModel

    init(viewModel: ProductViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.state {
                case .idle:
                    EmptyView()
                case .loading:
                    ProgressView()
                case .loaded(let products):
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(products) { product in
                                ProductViewContentView(
                                    imageUrl: product.thumbnail,
                                    title: product.title,
                                    price: String(format: "$%.2f", product.price)
                                )
                                .onAppear {
                                    if product == products.last {
                                        viewModel.loadMore()
                                    }
                                }
                            }
                        }
                        .padding()

                        if viewModel.isLoadingMore {
                            ProgressView()
                                .padding(.vertical, 16)
                        }
                    }
                case .error(let message):
                    Text(message)
                        .foregroundColor(.red)
                }
            }
            .navigationTitle("Product list")
        }
        .task {
            viewModel.fetchProducts()
        }
    }
}


struct ProductViewContentView: View {
    let imageUrl: String
    let title: String
    let price: String
    
    var body: some View {
        VStack(spacing: 8) {
            AsyncImage(url: URL(string: imageUrl)) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                        .frame(width: 120, height: 120)
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: 120, height: 120)
                        .clipped()
                case .failure:
                    Image(systemName: "photo.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .foregroundColor(.gray.opacity(0.5))
                @unknown default:
                    EmptyView()
                }
            }
            .frame(width: 120, height: 120)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)

            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .lineLimit(2)
            Text(price)
                .font(.callout)
                .foregroundColor(.secondary)
        }
    }
}


#Preview {
    ProductViewContentView(
        imageUrl: "https://cdn.dummyjson.com/product-images/beauty/essence-mascara-lash-princess/1.webp",
        title: "Product Name",
        price: "100000"
    )
}
