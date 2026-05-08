//
//  ExporeViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class ExporeViewModel: BaseViewModel {

    private(set) var state: ViewState<[Topic]> = .idle

    private let getTopicsUseCase: GetTopicsUseCase
    private let category: String

    init(
        getTopicsUseCase: GetTopicsUseCase,
        category: String = "anime"
    ) {
        self.getTopicsUseCase = getTopicsUseCase
        self.category = category
    }

    func fetchTopics() {
        state = .loading
        Task {
            do {
                let topics = try await getTopicsUseCase.execute(.init(category: category))
                state = .loaded(topics)
            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }
}
