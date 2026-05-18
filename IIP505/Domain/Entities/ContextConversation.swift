//
//  Context.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//
import Foundation

/// Only use UUID() when the data is created in-app, currently stay with String
struct ContextConversation: Identifiable, Sendable, Hashable {
    let id: String
    let imageURL: String?
    let color: String
    let subColor: String
//    let topics: [Topic]
}

//struct Topic: Identifiable, Sendable, Hashable {
//    let id: String
//    let title: String
//    let scenarios: [Scenario]
//}

struct Scenario: Identifiable, Sendable, Hashable {
    let id: String
    let title: String
    let lessons: [Lesson]
}

struct Lesson: Identifiable, Sendable, Hashable {
    let id: String
    let title: String
    let levels: [CEFRLevel]
}

enum CEFRLevel: String, Sendable, Hashable, CaseIterable {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"
    case c2 = "C2"

    var talkDurationInSec: Int {
        switch self {
        case .a1, .a2:
            return 300
        case .b1, .b2:
            return 420
        case .c1, .c2:
            return 600
        }
    }
}
