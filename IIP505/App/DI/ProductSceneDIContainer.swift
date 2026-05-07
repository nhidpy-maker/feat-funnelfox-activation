import Foundation
import SwiftUI

final class ProductSceneDIContainer {
    private let apiClient: any APIClientProtocol

    init(apiClient: any APIClientProtocol) {
        self.apiClient = apiClient
    }

    private func makeProductRemoteDataSource() -> any ProductRemoteDataSource {
        ProductRemoteDataSourceImplementation(apiClient: apiClient)
    }

    private func makeProductRepository() -> any ProductRepository {
        ProductRepositoryImpl(remoteDataSource: makeProductRemoteDataSource())
    }

    private func makeGetProductUseCase() -> GetProductUseCase {
        GetProductUseCase(repository: makeProductRepository())
    }

    private func makeProductViewModel() -> ProductViewModel {
        ProductViewModel(getProductUseCase: makeGetProductUseCase())
    }

    func makeProductView() -> ProductView {
        ProductView(viewModel: makeProductViewModel())
    }
}
