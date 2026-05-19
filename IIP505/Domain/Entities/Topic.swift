//
//  Topic.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//

public nonisolated struct Topic: Identifiable, Sendable, Hashable {
    public let id: Int
    public let title: String
    public let imageUrl: String
    public let status: TopicStatus
}

public enum TopicStatus: Sendable, Hashable {
    case completed
    case premium
    case none
}
