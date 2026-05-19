//
//  Context.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//
import Foundation

/// Only use UUID() when the data is created in-app, currently stay with String
nonisolated struct ContextConversation: Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let imageURL: String?
    let color: String
    let topics: [ConversationTopic]
}

nonisolated struct ConversationTopic: Identifiable, Sendable, Hashable {
    let id: String
    let title: String
    let scenarios: [ConversationScenario]
}

nonisolated struct ConversationScenario: Identifiable, Sendable, Hashable {
    let id: String
    let title: String
    let levels: [CEFRLevel]
}
