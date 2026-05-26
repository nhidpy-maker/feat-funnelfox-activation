//
//  ReportViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation
import SwiftUI

@MainActor
@Observable
class ReportViewModel: BaseViewModel {

    // MARK: - Mock data (replace with API call in a future sprint)

    private(set) var skills: [SkillProgress] = [
        "D1": 68, "D2": 79, "D3": 81,
        "D4": 76, "D5": 83, "D6": 78,
    ].toSkillProgress()
}

// MARK: - Dims → SkillProgress mapping

private extension Dictionary where Key == String, Value == Int {
    /// Converts a `{ "D1": 68, "D2": 79, … }` dims response to an ordered
    /// `[SkillProgress]` ready for `SkillProgressListView`.
    func toSkillProgress() -> [SkillProgress] {
        Self.dimMap.compactMap { dim, name, color in
            guard let value = self[dim] else { return nil }
            return SkillProgress(name: name, value: value, color: color)
        }
    }

    private static let dimMap: [(String, String, Color)] = [
        ("D1", "Pronunciation",   Color(hex: "9272F2")),
        ("D2", "Fluency",         Color(hex: "F46906")),
        ("D3", "Grammar",         Color(hex: "18CFD6")),
        ("D4", "Vocabulary",      Color(hex: "F66BA7")),
        ("D5", "Task Completion", Color(hex: "42CE0F")),
        ("D6", "Register",        Color(hex: "F66BF4")),
    ]
}
