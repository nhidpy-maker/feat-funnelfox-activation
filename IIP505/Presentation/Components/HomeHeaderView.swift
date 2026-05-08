//
//  HomeHeaderView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct HomeHeaderView: View {
    let streak: Int
    let isPro: Bool
    let title: String

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .font(AppFont.title1)
                .foregroundStyle(AppColor.textPrimary)

            Spacer()

            HStack(spacing: 12) {
                StreakBadgeView(count: streak)
                if isPro { ProBadgeView() }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }
}

// MARK: - Streak Badge

private struct StreakBadgeView: View {
    let count: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 16)
                .foregroundStyle(AppColor.Badge.streakAccent)

            Text("\(count)")
                .font(AppFont.custom(size: 14, weight: .bold, relativeTo: .subheadline))
                .foregroundStyle(AppColor.Badge.streakAccent)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(AppColor.Badge.streakBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColor.Badge.streakAccent, lineWidth: 1)
        )
    }
}

// MARK: - Pro Badge

private struct ProBadgeView: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "crown.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 16)
                .foregroundStyle(AppColor.Badge.proAccent)

            Text("Pro")
                .font(AppFont.custom(size: 14, weight: .bold, relativeTo: .subheadline))
                .foregroundStyle(AppColor.Badge.proAccent)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(AppColor.Badge.proBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColor.Badge.proBorder, lineWidth: 1)
        )
    }
}

#Preview {
    HomeHeaderView(streak: 2, isPro: true, title: "Home")
        .background(AppColor.Brand.primary50)
}
