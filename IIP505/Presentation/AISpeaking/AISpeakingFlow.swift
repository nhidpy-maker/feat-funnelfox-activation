//
//  AISpeakingFlow.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation

/// Describes the ordered sequence of AISpeakingRoute steps for one entry point.
/// Each tab (Home, Explore, …) picks a flow when launching the AI-speaking
/// experience. Adjust the cases in `fromHome` / `fromExplore` freely.
struct AISpeakingFlow {
    let steps: [AISpeakingRoute]

    static func fromHome() -> AISpeakingFlow {
        .init(steps: [.toScenario, .toSpeaking, .toSummary])
    }

    static func fromExplore() -> AISpeakingFlow {
        .init(steps: [.toScenario, .toSpeaking, .toQuiz, .toSummary])
    }

    /// Returns the next step after `current`, or `nil` when the flow ends.
    func nextStep(after current: AISpeakingRoute) -> AISpeakingRoute? {
        guard let idx = steps.firstIndex(of: current),
              idx + 1 < steps.count else { return nil }
        return steps[idx + 1]
    }
}
