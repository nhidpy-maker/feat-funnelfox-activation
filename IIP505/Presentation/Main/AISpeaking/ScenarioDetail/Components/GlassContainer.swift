//
//  GlassContainer.swift
//  IIP505
//
//  Created by Dux Nham on 15/5/26.
//
import SwiftUI

struct GlassContainer<Content: View>: View {
    let width: CGFloat?
    let height: CGFloat?
    let cornerRadius: CGFloat
    let padding: EdgeInsets
    let color: Color
    @ViewBuilder let content: Content

    init(
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        padding: EdgeInsets? = nil,
        cornerRadius: CGFloat? = nil,
        color: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius ?? 12
        self.padding = padding ??
            .init(top: 16, leading: 16, bottom: 16, trailing: 16)
        self.color = color ?? Color(hex: "545454").opacity(0.5)
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            //.frame(width: width, height: height)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(color)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(
                                    color: .white.opacity(1),
                                    location: 0.0
                                ),
                                .init(
                                    color: .white.opacity(0.0),
                                    location: 0.5
                                ),
                                .init(
                                    color: .white.opacity(0.5),
                                    location: 1.0
                                ),
                            ],
                            startPoint: UnitPoint(x: 0.2, y: 0),
                            endPoint: UnitPoint(x: 0.8, y: 1)
                        ),
                        lineWidth: 1
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
    }
}
