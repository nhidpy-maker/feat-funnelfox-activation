//
//  ExploreRoute.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation

enum ExploreRoute: Routable {
    case toScenarioDetail(lessonId: String)
    case toSpeaking(lessonId: String)
    case toQuiz(conversationId: String)
    case toSummary(conversationId: String)
}
