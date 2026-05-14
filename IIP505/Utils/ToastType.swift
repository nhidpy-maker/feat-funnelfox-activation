//
//  ToastType.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

enum ToastType {
    case success
    case error
    case warning
    case info

    var backgroundColor: Color {

        switch self {

        case .success:
            return Color(hex: "0D843E").opacity(0.7)

        case .error:
            return Color(hex: "FF3B30")

        case .warning:
            return Color(hex: "A5780E").opacity(0.7)

        case .info:
            return Color(hex: "1569A5").opacity(0.7)
        }
    }

    var borderColor: Color {
        switch self {

        case .success:
            return Color(hex: "26CF6C")

        case .error:
            return Color(hex: "FF3B30")

        case .warning:
            return Color(hex: "CF9D26")

        case .info:
            return Color(hex: "3EA3EB")
        }
    }

    var dropShadowColor: Color {
        switch self {

        case .success:
            return Color(hex: "26CF6C").opacity(0.5)

        case .error:
            return Color(hex: "FF3B30")

        case .warning:
            return Color(hex: "E4B545").opacity(0.5)

        case .info:
            return Color(hex: "38A1EE").opacity(0.5)
        }
    }

    var icon: String {
        switch self {

        case .success:
            return "ic_toast_success"

        case .error:
            return ""

        case .warning:
            return "ic_toast_warning"

        case .info:
            return "ic_toast_info"
        }
    }
}
