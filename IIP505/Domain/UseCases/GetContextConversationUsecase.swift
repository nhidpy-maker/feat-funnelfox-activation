//
//  GetContextConversationUsecase.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//
import Foundation

nonisolated struct GetContextConversationUsecase: UseCase {
    typealias Input = Void
    typealias Output = [ContextConversation]

    private let repository: any ContextConversationRepository

    init(repository: any ContextConversationRepository) {
        self.repository = repository
    }

    func execute(_ input: Void) async throws -> [ContextConversation] {
        try await repository.fetchAll()
    }
}
