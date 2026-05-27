//
//  LearningCard.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import Foundation

enum CardType: String, Codable {

    case starter = "Starter"
    case active = "Active"
    case behind = "Behind"
    case offPace = "OffPace"
}

extension CardType {
    static func from(
        _ value: String
    ) -> CardType {

        switch value.lowercased() {

        case "starter":
            return .starter

        case "active":
            return .active

        case "behind":
            return .behind

        case "offpace":
            return .offPace

        default:
            return .starter
        }
    }

    var title: String {
        switch self {
        case .starter:
            return "Ready to start"

        case .active:
            return "Great progress this week"

        case .behind:
            return "Slightly off pace"

        case .offPace:
            return "It's been a while"
        }
    }

    var content: String {
        switch self {
        case .starter:
            return "One quick session is all it takes to get started."

        case .active:
            return
                "You’ve completed 3 of 3 lessons this week. Keep your momentum going."

        case .behind:
            return
                "You've practised 1 of 3 lessons this week. A couple more and you're back on track."

        case .offPace:
            return
                "You've practised 0 of 3 lessons this week. One session today is enough to start again."
        }
    }

    var buttonContent: String {
        switch self {
        case .starter:
            return "Start Now"

        case .active:
            return "Continue learning"

        case .behind:
            return "Continue"

        case .offPace:
            return "Continue"
        }
    }

    var background: String {
        switch self {
        case .starter:
            return "img_card_starter"

        case .active:
            return "img_card_active"

        case .behind:
            return "img_card_behind"

        case .offPace:
            return "img_card_off_pace"
        }
    }
}

struct LearningCard {

    let type: CardType
}
