//
//  BackdropBlurView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import SwiftUI
import UIKit

struct BackdropBlurView: UIViewRepresentable {
    let radius: CGFloat

    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style(for: radius)))
    }

    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: style(for: radius))
    }

    private func style(for radius: CGFloat) -> UIBlurEffect.Style {
        switch radius {
        case ..<8:  return .systemUltraThinMaterial
        case 8..<16: return .systemThinMaterial
        default:     return .systemMaterial
        }
    }
}
