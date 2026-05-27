//
//  LanguageType.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import Foundation

enum LanguageType: Hashable, Sendable {
    case target
    case native

    var title: String {
        switch self {
        case .target: return "Target Language"
        case .native: return "Native Language"
        }
    }
}
