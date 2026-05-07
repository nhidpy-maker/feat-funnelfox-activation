//
//  ProductViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import Observation
import Foundation

@MainActor
@Observable
final class ProductViewModel: BaseViewModel {

    private(set) var state: ViewState<[Product]> = .idle
    private(set) var isLoadingMore = false
    private(set) var hasMore = true

    private let pageSize = 20
    private var currentSkip = 0
    private let getProductUseCase: GetProductUseCase

    init(getProductUseCase: GetProductUseCase) {
        self.getProductUseCase = getProductUseCase
    }

    func fetchProducts() {
        state = .loading
        currentSkip = 0
        hasMore = true
        Task {
            do {
                let products = try await getProductUseCase.execute(.init(limit: pageSize, skip: 0))
                currentSkip = products.count
                hasMore = products.count == pageSize
                state = .loaded(products)
            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }

    func loadMore() {
        guard hasMore, !isLoadingMore, case .loaded(let current) = state else { return }
        isLoadingMore = true
        Task {
            do {
                let newProducts = try await getProductUseCase.execute(.init(limit: pageSize, skip: currentSkip))
                currentSkip += newProducts.count
                hasMore = newProducts.count == pageSize
                state = .loaded(current + newProducts)
            } catch {
                // giữ nguyên data hiện tại nếu load more thất bại
            }
            isLoadingMore = false
        }
    }
}
