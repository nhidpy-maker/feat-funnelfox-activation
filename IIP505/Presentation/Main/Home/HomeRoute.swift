//
//  HomeRoute.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation

enum HomeRoute: Routable {
    case toSpeaking(id: String)
    case toScenarioDetail(id: String)
    case toQuiz(conversationId: String)
    case toSummary(conversationId: String)
}
