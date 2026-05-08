//
//  TopicRepository.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

public protocol TopicRepository: Sendable {
    func fetchTopics(category: String) async throws -> [Topic]
}
