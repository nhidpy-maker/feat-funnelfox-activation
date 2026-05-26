//
//  RetargetLoadingOverlay.swift
//  IIP505
//
//  Created by MacMini0054 on 26/5/26.
//

import SwiftUI

/// Full-screen loading overlay shown while POST /v1/learning/onboarding is in-flight.
/// Appears over the Report screen; dismissed automatically when `isUpdatingTarget` becomes false.
struct RetargetLoadingOverlay: View {
    var body: some View {
        ZStack {
            // Blurred dark backdrop
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Color(hex: "1a1e21").opacity(0.698))
                .ignoresSafeArea()

            // Content — vertically centred, width 320
            VStack(spacing: 44) {
                // Circular spinner on dark circle
                ZStack {
                    Circle()
                        .fill(Color(hex: "1a1e21"))
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Color(hex: "3EA5EF"))
                        .scaleEffect(2.0)
                }
                .frame(width: 80, height: 80)

                // Label block
                VStack(spacing: 12) {
                    Text("One moment please...")
                        .font(
                            AppFont.custom(
                                size: 20,
                                weight: .regular,
                                relativeTo: .title3
                            )
                        )
                        .foregroundStyle(Color(hex: "dfdfdf"))
                        .multilineTextAlignment(.center)
                        .kerning(-0.4)

                    Text("Re-designing your\npersonal learning path...")
                        .font(
                            AppFont.custom(
                                size: 28,
                                weight: .bold,
                                relativeTo: .title
                            )
                        )
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .kerning(-0.4)
                }
            }
            .frame(width: 320)
        }
    }
}

#Preview {
    RetargetLoadingOverlay()
}
