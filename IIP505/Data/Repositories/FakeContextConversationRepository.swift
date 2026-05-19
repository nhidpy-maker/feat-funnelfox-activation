//
//  FakeContextConversationRepository.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//
nonisolated final class FakeContextConversationRepository: ContextConversationRepository {
    func fetchAll() async throws -> [ContextConversation] {
        ContextConversation.previewSamples
    }
}
