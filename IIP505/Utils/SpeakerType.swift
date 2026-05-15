//
//  SpeakerType.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

enum SpeakerType {
    case chatbot
    case user
    
    var color: Color {
        switch self {
        case .chatbot:
            return Color.white
        case .user:
            return Color(hex: "ADDDFF")
        }
    }
}
