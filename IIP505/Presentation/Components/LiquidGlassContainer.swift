//
//  LiquidGlassContainer.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct LiquidGlassContainer<Content: View>: View {
    let content: Content
    let primaryColor: Color
    let secondaryColor: Color

    init(
        primaryColor: Color = Color(hex: "A8A8A8"),
        secondaryColor: Color = .white,
        @ViewBuilder content: () -> Content,
    ) {
        self.content = content()
        self.primaryColor = primaryColor
        self.secondaryColor = secondaryColor
    }

    private var backgroundColor: Color {
        primaryColor.opacity(0.5)
    }

    private var borderColor: [Color] {
        [
            secondaryColor,
            .clear,
            secondaryColor.opacity(0.5),
        ]
    }

    private var shape: some InsettableShape {
        Capsule(style: .continuous)
    }

    private var borderGradient: LinearGradient {
        LinearGradient(
            colors: borderColor,
            startPoint: .topLeading,
            endPoint: .bottomTrailing,
        )
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        if #available(iOS 26.0, *) {
            shape
                .fill(backgroundColor)
                .glassEffect(.regular.interactive())
        } else {
            shape
                .fill(backgroundColor)
                .fill(.ultraThinMaterial)
        }
    }

    var body: some View {
        content
            .padding(15)
            .background(backgroundLayer)
            .overlay(
                shape.stroke(borderGradient, lineWidth: 1)
            )
    }
}

private struct ProgressView: View {
    @Binding var process: Float

    var body: some View {
        Text("\(Int(process * 100))%")
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundColor(.white)
    }
}

#Preview("Button") {
    LiquidGlassContainer(
        primaryColor: Color(hex: "A8A8A8"),
        secondaryColor: Color.white,
    ) {
        Image(systemName: "xmark")
            .font(.title)
            .foregroundStyle(.white)
    }
}

#Preview("Text holder") {
    LiquidGlassContainer {
        Text(
            "Try: Nice to meet you too, Jamie. I'm…Try: Nice to meet you too, Jamie. I'm…Try: Nice to meet you too, Jamie."
        )
    }
}

#Preview("Icon + Text") {
    LiquidGlassContainer(
        primaryColor: Color(hex: "A8A8A8"),
        secondaryColor: Color.white,
    ) {
        HStack {
            Image(systemName: "xmark")
                .font(.title)
                .foregroundStyle(.white)

            Text(
                "Try: Nice to meet you too, Jamie"
            )
        }
    }
}
