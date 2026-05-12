//
//  LiquidGlassContainer.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct LiquidGlassContainer<Content: View>: View {
    let content: Content
    @Binding var process: Float

    init(
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        _process = .constant(0)
    }

    private var backgroundColor = Color(hex: "A8A8A8").opacity(0.5)
    private var shape: some InsettableShape {
        Capsule(style: .continuous)
    }

    private var borderGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white,
                .clear,
                Color.white.opacity(0.5),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing,
        )
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        if #available(iOS 26.0, *) {
            shape
                .fill(backgroundColor)
//                .glassEffect(.regular.interactive())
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
//            .overlay(
//                shape.background(Color.pink)
//            )
    }
}

//private struct Pro

#Preview("Button") {
    LiquidGlassContainer {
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
    LiquidGlassContainer {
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
