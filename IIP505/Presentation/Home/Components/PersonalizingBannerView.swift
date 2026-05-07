//
//  PersonalizingBannerView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct PersonalizingBannerView: View {
    var onLearnMore: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [AppColor.Brand.primary50.opacity(0), AppColor.Brand.primary50],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 80)

            HStack(alignment: .center, spacing: 12) {
                Image(systemName: "graduationcap.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .foregroundStyle(AppColor.Brand.primary)
                    .padding(15)
                    .background(AppColor.Brand.primary50)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Personalizing for you")
                            .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .callout))
                            .foregroundStyle(AppColor.textPrimary)

                        Text("Upcoming lessons change based on how you speak — not a fixed course")
                            .font(AppFont.footnote)
                            .foregroundStyle(AppColor.textSecondary)
                            .lineSpacing(3)
                    }

                    Button(action: { onLearnMore?() }) {
                        Text("How we tailored your learning")
                            .font(AppFont.custom(size: 12, weight: .semibold, relativeTo: .caption))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(AppColor.Brand.primary)
                            .clipShape(Capsule())
                            .shadow(color: AppColor.Brand.primary.opacity(0.4), radius: 3, x: 0, y: 2)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
    }
}

#Preview {
    PersonalizingBannerView()
        .background(AppColor.Brand.primary50)
}
