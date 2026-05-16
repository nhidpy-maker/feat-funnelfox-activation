//
//  DetailTopicViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import Observation
import Foundation


@MainActor
@Observable
class DetailTopicViewModel: BaseViewModel {
    let topicName: String
    private(set) var state: ViewState<[Topic]> = .idle

    private let getTopicsUseCase: GetTopicsUseCase
    private let category: String

    init(
        category: String,
        topicName: String,
        getTopicsUseCase: GetTopicsUseCase
    ) {
        self.category = category
        self.topicName = topicName
        self.getTopicsUseCase = getTopicsUseCase
    }

    func fetchTopic() {
        Task {
            do {
                state = .loading
                let topics = try await getTopicsUseCase.execute(.init(category: category))
                state = .loaded(topics)
            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }
}
