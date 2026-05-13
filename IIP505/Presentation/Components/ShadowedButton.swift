//
//  ShadowedButton.swift
//  IIP505
//
//  Created by MacMini0054 on 13/5/26.
//

import SwiftUI

struct ShadowedButton<Content: View>: View {
    let content: Content
    let background: Color
    let innerShadow: Color
    let dropShadow: Color
    let cornerRadius: CGFloat
    @State private var isHolding: Bool = false

    init(
        background: Color,
        innerShadow: Color,
        dropShadow: Color,
        cornerRadius: CGFloat = 10,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.innerShadow = innerShadow
        self.dropShadow = dropShadow
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous, )
    }

    var body: some View {
        content
            .padding(10)
            .background(
                shape
                    .fill(background)
//                    .shadow(
//                        color: dropShadow,
//                        radius: 10,
//                        x: 0,
//                        y: 8,
//                    )
                    .overlay(
                        shape.fill(
                            .shadow(
                                .inner(
                                    color: innerShadow.opacity(0.5),
                                    radius: 14.21,
                                    x: -14.21,
                                    y: -9.47,
                                )
                            )
                        )
                    )
                    .overlay(
                        shape.fill(
                            .shadow(
                                .inner(
                                    color: innerShadow.opacity(0.6),
                                    radius: 5.92,
                                    x: 3.55,
                                    y: 7.11,
                                )
                            )
                        )
                    )
                    .overlay(
                        shape.fill(
                            .shadow(
                                .inner(
                                    color: innerShadow.opacity(0.5),
                                    radius: 3.5,
                                    x: -2.37,
                                    y: -2.37,
                                )
                            )
                        )
                    )
            )
    }
}

#Preview {
    ShadowedButton(
        background: Color(hex: "18C835"),
        innerShadow: Color(hex: "F4FEFF").opacity(0.4),
        dropShadow: Color(hex: "1AE53C").opacity(0.6),
        cornerRadius: 40
    ) {
        Image("ic_micro")
    }
}
