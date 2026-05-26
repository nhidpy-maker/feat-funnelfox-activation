//
//  ProPlanCardView.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

struct ProPlanCardView: View {
    let onGoPro: () -> Void

    private let screenWidth = windowWidth()

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 10) {
                Text("You're using Pro Plan")
                    .font(
                        AppFont.custom(
                            size: 16,
                            weight: .bold,
                            relativeTo: .headline
                        )
                    )
                    .foregroundStyle(Color(hex: "5D5D5D"))

                Text(
                    "Enjoy unlimited AI conversations and practice anytime you want."
                )
                .font(
                    AppFont.custom(
                        size: 14,
                        weight: .regular,
                        relativeTo: .subheadline
                    )
                )
                .foregroundStyle(Color(hex: "7A7A7A"))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: screenWidth * 0.6)

            Spacer()
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 30)
        .frame(maxWidth: .infinity)
        .background {
            Image("img_pro_plan_card")
                .resizable()
                .scaledToFill()
                .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 4)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    ProPlanCardView(onGoPro: {})
}
