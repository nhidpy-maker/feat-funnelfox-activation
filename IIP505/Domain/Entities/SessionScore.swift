//
//  SessionScore.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import Foundation

public nonisolated struct SessionScore: Sendable, Hashable {
    public let overallScore: Int
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int
    public let summary: [String]
    public let topTip: String?
    public let weakestDimension: String?

    public init(
        overallScore: Int,
        d1Pronunciation: Int,
        d2Fluency: Int,
        d3Grammar: Int,
        d4Vocabulary: Int,
        d5Task: Int,
        d6Register: Int,
        summary: [String],
        topTip: String?,
        weakestDimension: String?
    ) {
        self.overallScore = overallScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.summary = summary
        self.topTip = topTip
        self.weakestDimension = weakestDimension
    }
}
