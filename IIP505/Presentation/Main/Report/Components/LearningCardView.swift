//
//  LearningCardView.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct LearningCardView: View {
    let card: CardType
    let onTap: () -> Void

    var body: some View {
        Image(card.background)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 30))
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(card.title)
                        .font(
                            AppFont.custom(
                                size: 18,
                                weight: .bold,
                                relativeTo: .headline
                            )
                        )
                        .shadow(color: .black.opacity(0.2), radius: 0, x: 0, y: 1)
                        .foregroundStyle(.white)

                    Text(card.content)
                        .font(
                            AppFont.custom(
                                size: 14,
                                weight: .regular,
                                relativeTo: .subheadline
                            )
                        )
                        .shadow(color: .black.opacity(0.2), radius: 0, x: 0, y: 1)
                        .foregroundStyle(.white)

                    Button(action: onTap) {
                        Text(card.buttonContent)
                            .font(
                                AppFont.custom(
                                    size: 14,
                                    weight: .bold,
                                    relativeTo: .subheadline
                                )
                            )
                            .foregroundStyle(Color(hex: "424242"))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(.white))
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
                .frame(maxWidth: 240, alignment: .leading)
            }
    }
}

#Preview("Starter") {
    LearningCardView(card: .starter, onTap: {})
        .padding()
}

#Preview("Active") {
    LearningCardView(card: .active, onTap: {})
        .padding()
}

#Preview("Behind") {
    LearningCardView(card: .behind, onTap: {})
        .padding()
}

#Preview("Off Pace") {
    LearningCardView(card: .offPace, onTap: {})
        .padding()
}
