//
//  GlassButton.swift
//  IIP505
//
//  Created by Dux Nham on 15/5/26.
//
import SwiftUI

struct GlassButton<Content: View>: View {
    let action: () -> Void
    let cornerRadius: CGFloat?
    let width: CGFloat?
    let height: CGFloat?
    let padding: EdgeInsets
    @ViewBuilder let content: Content

    init(
        action: @escaping () -> Void,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        padding: EdgeInsets = .init(
            top: 16,
            leading: 16,
            bottom: 16,
            trailing: 16
        ),
        @ViewBuilder content: () -> Content
    ) {
        self.action = action
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = content()
    }

    init(
        title: String,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        padding: EdgeInsets = .init(
            top: 16,
            leading: 40,
            bottom: 16,
            trailing: 40
        ),
        action: @escaping () -> Void
    ) where Content == Text {
        self.action = action
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = Text(title)
    }

    var body: some View {
        Button(action: action) {
            if #available(iOS 26.0, *) {
                content
                    .padding(padding)
                    .glassEffect(.regular.tint(Color(hex: "D9D9D9").opacity(0.5)))
            } else {
                content
                    .padding(padding)
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius ?? 0)
                            .fill(
                                Color(hex: "D9D9D9").opacity(0.5)
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius ?? 0)
                            .strokeBorder(
                                LinearGradient(
                                    stops: [
                                        .init(
                                            color: .white.opacity(0.8),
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
            }
        }
        
    }
}

struct PrimaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.buttonStyle(.glass)
        } else {
            content
        }
    }
}

extension View {
    func primaryButtonStyle() -> some View {
        self.modifier(PrimaryButtonModifier())
    }
}
    
    
#Preview {
    ZStack {
        Color(.blue)
        GlassButton(action: {}, cornerRadius: 24) {
            Text(
                "Hello, Workd!"
            )
            .foregroundStyle(.white)
        }
    }
    
}
