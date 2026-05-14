//
//  File.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

struct ToastModel: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let duration: TimeInterval
    let type: ToastType
    
    init(message: String, duration: TimeInterval = 3.0, type: ToastType = .info) {
        self.message = message
        self.duration = duration
        self.type = type
    }
    
    static func == (lhs: ToastModel, rhs: ToastModel) -> Bool { lhs.id == rhs.id }
}
