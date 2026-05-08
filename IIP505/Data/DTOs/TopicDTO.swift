//
//  TopicDTO.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import Foundation

nonisolated struct TopicDTO: Decodable, Sendable {
    let id: Int
    let title: String
    let imageUrl: String
    let status: String?

    func toDomain() -> Topic {
        let mappedStatus: TopicStatus
        switch status?.lowercased() {
        case "completed": mappedStatus = .completed
        case "premium":   mappedStatus = .premium
        default:          mappedStatus = .none
        }

        return Topic(
            id: id,
            title: title,
            imageUrl: imageUrl,
            status: mappedStatus
        )
    }
}

nonisolated struct TopicListResponseDTO: Decodable, Sendable {
    let topics: [TopicDTO]
    let total: Int
}
