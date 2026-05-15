//
//  ExploreRoute.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation

enum ExploreRoute: Routable {
    case detailTopic(category: String, displayName: String)
    case learning(AISpeakingRoute)
}
