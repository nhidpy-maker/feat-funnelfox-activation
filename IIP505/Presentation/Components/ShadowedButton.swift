//
//  ShadowedButton.swift
//  IIP505
//
//  Created by MacMini0054 on 13/5/26.
//

import SwiftUI

private struct ShadowedButtonStyle: ButtonStyle {
    let background: Color
    let cornerRadius: CGFloat

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(20)
            .background(
                shape
                    .fill(
                        background
                            .shadow(
                                .inner(
                                    color: .white.opacity(0.5),
                                    radius: 3.5,
                                    x: -2.37,
                                    y: -2.37,
                                )
                            )
                            .shadow(
                                .inner(
                                    color: .white.opacity(0.6),
                                    radius: 5.92,
                                    x: 3.55,
                                    y: 7.11,
                                )
                            )
                            .shadow(
                                .inner(
                                    color: .white.opacity(0.5),
                                    radius: 14.21,
                                    x: -14.21,
                                    y: -9.47,
                                )
                            )
                    )
                    .shadow(
                        color: background.opacity(0.5),
                        radius: 10,
                        x: 0,
                        y: 8,
                    )
            )
//            .scaleEffect(configuration.isPressed ? 1.1 : 1.0)
//            .animation(
//                .spring(response: 0.3, dampingFraction: 0.6),
//                value: configuration.isPressed
//            )
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}

struct ShadowedButton<Content: View>: View {
    let content: Content
    let background: Color
    let cornerRadius: CGFloat
    let onClick: () -> Void
    let onPressingChanged: ((Bool) -> Void)?

    @State private var isPressing: Bool = false

    init(
        background: Color,
        cornerRadius: CGFloat = 10,
        onClick: @escaping () -> Void = {},
        onPressingChanged: ((Bool) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.cornerRadius = cornerRadius
        self.onClick = onClick
        self.onPressingChanged = onPressingChanged
        self.content = content()
    }

    var body: some View {
        Button(action: onClick) {
            content
        }
        .buttonStyle(
            ShadowedButtonStyle(
                background: background,
                cornerRadius: cornerRadius
            )
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isPressing else { return }
                    isPressing = true
                    onPressingChanged?(true)
                }
                .onEnded { _ in
                    guard isPressing else { return }
                    isPressing = false
                    onPressingChanged?(false)
                }
        )
    }
}

#Preview("Icon button") {
    ShadowedButton(
        background: Color(hex: "3EA5EF"),
        cornerRadius: 40,
        onClick: {}
    ) {
        Image("ic_micro")
    }
}

#Preview("Text button") {
    ShadowedButton(
        background: Color(hex: "3EA5EF"),
        cornerRadius: 30,
        onClick: {}
    ) {
        Text("I'm ready — start now!")
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
    }
}
