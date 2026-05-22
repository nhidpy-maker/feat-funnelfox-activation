//
//  NoLessonSheetContent.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

import SwiftUI

struct NoLessonSheetContent: View {
    let onTryAgain: () -> Void
    let onBackToHome: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Text("Couldn't Create Lesson")
                .font(AppFont.custom(size: 20, weight: .bold, relativeTo: .largeTitle))
                .fontWeight(.bold)
                .foregroundStyle(Color(hex: "0A0A0A"))

            Text(
                "Something went wrong while generating your lesson. Please try again or return to the home screen."
            )
            .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .largeTitle))
            .fontWeight(.medium)
            .foregroundStyle(Color(hex: "4A5565"))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)

        Image("ic_no_lesson")
            .resizable()
            .scaledToFill()
            .frame(width: 207, height: 154)
            .padding(.vertical, 10)

        Group {
            MainButton(action: onTryAgain) {
                Text("Try again")
                    .foregroundStyle(.white)
                    .font(
                        AppFont.custom(
                            size: 16,
                            weight: .semibold,
                            relativeTo: .title2
                        )
                    )
                    .frame(maxWidth: .infinity)
            }

            OutlinedButton(title: "Back to Home", action: onBackToHome)
        }
        .padding(.horizontal, 16)
    }
}

#Preview {
    ZStack {
        Color.white.ignoresSafeArea()
        VStack {
            Spacer()
            NoLessonSheetContent(
                onTryAgain: { print("try again") },
                onBackToHome: { print("back to home") }
            )
        }
    }
}
