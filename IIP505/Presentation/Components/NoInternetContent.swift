//
//  NoInternetContent.swift
//  IIP505
//
//  Created by Tran Anh Quan on 15-05-2026.
//

import SwiftUI

struct NoInternetContent: View {
    var onTryAgain: () -> Void = {}
    var onBackToHome: () -> Void = {}

    var body: some View {
        VStack(spacing: 12) {
            Image("img_no_internet")
                .resizable()
                .scaledToFit()
                .frame(width: 188, height: 188)

            Text("Please Try Again or return to the Home page to explore and discover even more features")
                .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(Color(hex: "#4A5565"))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 20)

            VStack(spacing: 10) {
                ShadowedButton(
                    background: Color(hex: "#3EA5EF"),
                    cornerRadius: 24,
                    onClick: onTryAgain
                ) {
                    HStack(spacing: 8) {
                        Text("Try again")
                            .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .body))
                            .foregroundStyle(.white)
                        Image("ic_refresh")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                }

                OutlinedButton(title: "Back to Home", action: onBackToHome)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

#Preview {
    ZStack {
        Color(hex: "#EDF2F8").ignoresSafeArea()
        VStack {
            Spacer()
            NoInternetContent()
        }
    }
}
