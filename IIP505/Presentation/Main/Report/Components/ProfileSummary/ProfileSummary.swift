//
//  ProfileSummary.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct ProfileSummary: View {

    var body: some View {
        VStack {
            HStack {
                ProfileImageView(
                    profileImage: "",
                    size: 60,
                    onEditImage: {},
                )

                Spacer().frame(width: 20)

                Text("Quang")
                    .font(
                        AppFont.custom(
                            size: 22,
                            weight: .bold,
                            relativeTo: .largeTitle
                        )
                    )
                    .foregroundStyle(.black)
                    .truncationMode(.tail)
                    .lineLimit(1)

                Spacer()
                
                ScoreView(score: 80, size: 60, onTooltipTap: {})
            }.frame(maxWidth: .infinity)

            TargetCardView(
                target: "Pass an English-speaking job interview",
                levelTarget: "B2",
                duration: 6,
                onTargetModification: {}
            )
        }.frame(maxWidth: .infinity)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color(hex: "EFEFEF").opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 30).stroke(
                    LinearGradient(
                        colors: [
                            .white,
                            .white.opacity(0),
                            .white.opacity(0.5),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing,
                    ),
                    lineWidth: 2
                )
            )
    }
}

#Preview {
    ProfileSummary()
}
