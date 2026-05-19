//
//  ContextConversationRepository.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//
protocol ContextConversationRepository: Sendable {
    func fetchAll() async throws -> [ContextConversation]
}
