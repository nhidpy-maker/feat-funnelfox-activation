//
//  QuizItem.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import SwiftUI

struct QuizItem: View {
    enum Style {
        case `default`
        case correct
        case incorrect
    }

    let text: String
    let style: Style
    let action: () -> Void

    init(text: String, style: Style = .default, action: @escaping () -> Void = {}) {
        self.text = text
        self.style = style
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            GlassCard(fillColor: fillColor, accentColor: accentColor) {
                Text(text)
                    .font(AppFont.callout)
                    .tracking(-0.4)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 10.5, x: 0, y: 2)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, minHeight: 52)
            }
        }
        .buttonStyle(.plain)
    }

    private var fillColor: Color {
        switch style {
        case .default:   return AppColor.Quiz.defaultFill.opacity(0.25)
        case .correct:   return AppColor.Quiz.correctFallback.opacity(0.5)
        case .incorrect: return AppColor.Quiz.incorrectFallback.opacity(0.5)
        }
    }

    private var accentColor: Color {
        switch style {
        case .default:   return .white
        case .correct:   return AppColor.Quiz.correctAccent
        case .incorrect: return AppColor.Quiz.incorrectAccent
        }
    }
}

#Preview {
    ZStack {
        Color(red: 18/255, green: 38/255, blue: 70/255).ignoresSafeArea()
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                QuizItem(text: "things you're good at", style: .default)
                QuizItem(text: "things you're good at", style: .correct)
            }
            HStack(spacing: 12) {
                QuizItem(text: "things you're good at", style: .incorrect)
                QuizItem(text: "things you're good at", style: .default)
            }
        }
        .padding(20)
    }
}
