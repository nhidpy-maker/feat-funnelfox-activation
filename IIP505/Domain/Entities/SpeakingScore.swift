//
//  LessionScore.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import Foundation

struct SpeakingScore: Sendable {
    struct Scores: Sendable {
        let vocabulary: Double
        let pronunciation: Double
        let mission: Double
        let language: Double
    }
    let scores: Scores
    let summary: [String]
    let topTip: String?
    let weakestDimension: String?
}
