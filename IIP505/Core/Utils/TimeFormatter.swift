//
//  TimeFormatter.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import Foundation

public enum TimeFormatter {
    public static func mmSS(seconds: Int) -> String {
        let clamped = max(seconds, 0)
        let m = clamped / 60
        let s = clamped % 60
        return String(format: "%02d:%02d", m, s)
    }
}
