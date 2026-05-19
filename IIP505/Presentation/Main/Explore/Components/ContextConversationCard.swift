//
//  ContextConversationCard.swift
//  IIP505
//
//  Created by Dux Nham on 18/5/26.
//

import SwiftUI

struct ContextConversationCard: View {
    let context: ContextConversation
    var isSelected: Bool = true

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image(context.imageURL ?? "")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            ZStack {
                LinearGradient(
                    colors: [Color(hex: "111111").opacity(0), .black.opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(context.name)
                        .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if isSelected {
                        Text("\(context.topics.count) topics")
                            .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                            .foregroundStyle(Color(hex: "E2E1E1"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.horizontal, 12)
                .padding(.vertical, 18)
            }
            .frame(maxWidth: .infinity, minHeight: 77)
        }
        .frame(width: 165, height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(hex: context.color).opacity(0.8), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
    }
}

#Preview {
    ZStack {
        Color.gray.opacity(0.3).ignoresSafeArea()
        ContextConversationCard(context: ContextConversation.previewSamples[1])
    }
}
