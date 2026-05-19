//
//  ExporeViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import Foundation
import Observation

extension ExploreView {
    @Observable
    final class ExploreViewModel: BaseViewModel {
        private(set) var contextConversations: [ContextConversation] = []
        private(set) var isLoading: Bool = false
        private(set) var errorMessage: String? = nil

        private let getContextConversationsUseCase: GetContextConversationUsecase

        init(getContextConversationsUseCase: GetContextConversationUsecase) {
            self.getContextConversationsUseCase = getContextConversationsUseCase
        }

        func loadContextConversations() async {
            isLoading = true
            errorMessage = nil
            do {
                contextConversations = try await getContextConversationsUseCase.execute()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}

