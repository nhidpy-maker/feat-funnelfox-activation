//
//  ProfileSummary.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct ProfileSummary: View {
    @State private var currentTarget = "Pass an English-speaking job interview"
    @State private var currentLevel = "B2"
    @State private var currentDuration = 6

    @State private var showTargetEditor = false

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
                target: currentTarget,
                levelTarget: currentLevel,
                duration: currentDuration,
                onTargetModification: { showTargetEditor = true }
            )
        }
        .frame(maxWidth: .infinity)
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
                    endPoint: .trailing
                ),
                lineWidth: 2
            )
        )
        .baseBottomSheet(
            isPresented: $showTargetEditor,
            title: "Your Target",
            showDragHandler: true
        ) {
            TargetModifyBottomSheet(
                target: currentTarget,
                targetLevel: currentLevel,
                learningDuration: currentDuration,
                onConfirm: { newTarget, newLevel, newDuration in
                    // Update displayed data — sheet self-dismisses via @Environment(\.dismiss)
                    currentTarget   = newTarget
                    currentLevel    = newLevel
                    currentDuration = newDuration
                    // AC4: retarget API call + loading overlay goes here in a future sprint
                }
            )
        }
    }
}

#Preview {
    ProfileSummary()
}
