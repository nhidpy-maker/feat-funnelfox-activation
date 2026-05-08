import Foundation
import SwiftUI

final class HomeSceneDIContainer {
    private let apiClient: any APIClientProtocol

    init(apiClient: any APIClientProtocol) {
        self.apiClient = apiClient
    }

    func makeHomeView() -> HomeView {
        HomeView()
    }
}
