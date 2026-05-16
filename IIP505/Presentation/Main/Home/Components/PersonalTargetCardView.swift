//
//  PersonalTargetCardView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct PersonalTargetCardView: View {
    let target: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "scope")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(AppColor.Badge.streakAccent)

                Text("Your Personal Target")
                    .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .callout))
                    .foregroundStyle(AppColor.textPrimary)
            }

            Text(target)
                .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .subheadline))
                .foregroundStyle(AppColor.textSecondary)
                .lineSpacing(3)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 16, x: 0, y: 4)
        .padding(.horizontal, 24)
    }
}

#Preview {
    PersonalTargetCardView(
        target: "I can join online discussions (Reddit, Discord, etc.) and express opinions clearly"
    )
    .background(AppColor.Brand.primary50)
}
