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
    /// Lesson the row should start when tapped. Populated by the Explore VM
    /// from the API's `availableLessons[].lessonId` (recommended first, else
    /// first available). `nil` keeps the row visually identical but inert.
    let lessonId: String?

    init(
        id: String,
        title: String,
        levels: [CEFRLevel],
        lessonId: String? = nil
    ) {
        self.id = id
        self.title = title
        self.levels = levels
        self.lessonId = lessonId
    }
}
