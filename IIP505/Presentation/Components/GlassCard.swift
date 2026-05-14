//
//  GlassCard.swift
//  IIP505
//
//  Created by Tran Anh Quan on 14-05-2026.
//

import SwiftUI

struct GlassCard<Content: View>: View {
    let cornerRadius: CGFloat
    let fillColor: Color
    let accentColor: Color
    let padding: CGFloat
    let content: Content

    init(
        cornerRadius: CGFloat = 16,
        fillColor: Color,
        accentColor: Color,
        padding: CGFloat = 10,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.fillColor = fillColor
        self.accentColor = accentColor
        self.padding = padding
        self.content = content()
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: cornerRadius) }

    private var borderGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: accentColor, location: 0),
                .init(color: accentColor.opacity(0), location: 0.5),
                .init(color: accentColor.opacity(0.5), location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var body: some View {
        content
            .padding(padding)
            .background {
                ZStack {
                    BackdropBlurView(radius: 17.5)
                    shape.fill(fillColor)
                }
                .clipShape(shape)
            }
            .overlay {
                shape.stroke(borderGradient, lineWidth: 1)
            }
    }
}

#Preview {
    ZStack {
        Color(red: 18/255, green: 38/255, blue: 70/255).ignoresSafeArea()
        VStack(spacing: 12) {
            GlassCard(fillColor: Color(hex: "767676").opacity(0.5), accentColor: .white) {
                Text("Default card")
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            GlassCard(fillColor: Color(hex: "0d843e").opacity(0.5), accentColor: Color(hex: "26cf6c")) {
                Text("Correct card")
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            GlassCard(fillColor: Color(hex: "ad0808").opacity(0.5), accentColor: Color(hex: "ea4b4b")) {
                Text("Incorrect card")
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
    }
}
