//
//  SecondButton.swift
//  IIP505
//
//  Created by Dux Nham on 15/5/26.
//
import SwiftUI

struct SecondButton<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: Content
    let width: CGFloat?
    let height: CGFloat?
    let padding: EdgeInsets

    init(
        action: @escaping () -> Void,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        padding: EdgeInsets = .init(top: 16, leading: 40, bottom: 16, trailing: 40),
        @ViewBuilder content: () -> Content
    ) {
        self.action = action
        self.width = width
        self.height = height
        self.padding = padding
        self.content = content()
    }

    init(
        title: String,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        padding: EdgeInsets = .init(top: 16, leading: 40, bottom: 16, trailing: 40),
        action: @escaping () -> Void
    ) where Content == Text {
        self.action = action
        self.width = width
        self.height = height
        self.padding = padding
        self.content = Text(title)
    }

    var body: some View {
        Button(action: action) {
            content
                .padding(padding)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(
                            Color(hex: "D9D9D9").opacity(0.5)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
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
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 16) {
        SecondButton(title: "Continue") {
            print("Tapped title")
        }

        SecondButton(action: { print("Tapped icon") }) {
            Image("ic_rocket")
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
        }

        SecondButton(action: { print("Tapped combo") }) {
            HStack(spacing: 8) {
                Image("ic_rocket")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                Text("Launch")
            }
        }
    }
    .padding(16)
    .background(Color.blue)
}
