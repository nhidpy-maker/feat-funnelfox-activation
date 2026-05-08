//
//  Topic.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

public nonisolated enum TopicStatus: String, Sendable, Equatable {
    case none
    case completed
    case premium
}

public nonisolated struct Topic: Identifiable, Equatable, Sendable {
    public let id: Int
    public let title: String
    public let imageUrl: String
    public let status: TopicStatus

    public init(
        id: Int,
        title: String,
        imageUrl: String,
        status: TopicStatus
    ) {
        self.id = id
        self.title = title
        self.imageUrl = imageUrl
        self.status = status
    }
}
