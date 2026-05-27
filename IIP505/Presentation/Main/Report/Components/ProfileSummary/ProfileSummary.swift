//
//  ProfileSummary.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct ProfileSummary: View {
    let user: User?
    let lScore: Int
    let onTargetUpdate: (String, String, Int) -> Void   // (specificTarget, cefrRaw, deadlineWeeks)

    @State private var currentTarget = ""
    @State private var currentLevel = ""
    @State private var currentDuration = 0
    @State private var showTargetEditor = false

    var body: some View {
        VStack {
            HStack {
                ProfileImageView(
                    profileImageURL: user?.avatar,
                    size: 60,
                    onEditImage: {}
                )

                Spacer().frame(width: 20)

                Text(user?.displayName ?? "")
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

                ScoreView(score: Double(lScore), size: 60, onTooltipTap: {})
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
        .onChange(of: user, initial: true) { _, u in
            currentTarget   = u?.onboardingData?.specificTarget ?? ""
            currentLevel    = u?.onboardingData?.targetCEFR ?? ""
            currentDuration = (u?.onboardingData?.deadlineWeeks ?? 0) / 4
        }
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
                    currentTarget   = newTarget
                    currentLevel    = newLevel
                    currentDuration = newDuration
                    onTargetUpdate(newTarget, newLevel, newDuration * 4)  // months → weeks
                }
            )
        }
    }
}

#Preview {
    ProfileSummary(user: nil, lScore: 0, onTargetUpdate: { _, _, _ in })
}
