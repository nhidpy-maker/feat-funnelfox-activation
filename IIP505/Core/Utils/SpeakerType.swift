//
//  SpeakerType.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

enum SpeakerType {
    case mascot
    case user
    
    var color: Color {
        switch self {
        case .mascot:
            return Color.white
        case .user:
            return Color(hex: "ADDDFF")
        }
    }
}
