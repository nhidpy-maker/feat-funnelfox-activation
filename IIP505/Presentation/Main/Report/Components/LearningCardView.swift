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
    
    private let screenWidth = windowWidth()

    var body: some View {
        ZStack(alignment: .leading) {
            VStack(alignment: .leading, spacing: 10) {
                Text(card.title)
                    .font(
                        AppFont.custom(
                            size: 18,
                            weight: .bold,
                            relativeTo: .headline
                        )
                    )
                    .foregroundStyle(.white)

                Text(card.content)
                    .font(
                        AppFont.custom(
                            size: 14,
                            weight: .regular,
                            relativeTo: .subheadline
                        )
                    )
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
                .shadow(color: .white.opacity(0.4), radius: 6, x: 0, y: 2)
                .buttonStyle(.plain)
            }
            .padding(16)
            .frame(maxWidth: screenWidth * 0.6, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Image(card.background)
                .resizable()
                .scaledToFill()
        )
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .shadow(
            color: Color(hex: "0B568D").opacity(0.25),
            radius: 12,
            x: 0,
            y: 6
        )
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
