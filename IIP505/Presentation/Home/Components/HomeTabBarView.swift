//
//  HomeTabBarView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct HomeTabBarView: View {
    @Binding var selectedTab: HomeTab

    var body: some View {
        VStack(spacing: 0) {
            tabContainer
            homeIndicator
        }
        .background(.ultraThinMaterial)
    }

    private var tabContainer: some View {
        HStack(spacing: 0) {
            tabItem(tab: .home,    icon: "house.fill",     label: "Home")
            tabItem(tab: .explore, icon: "safari",         label: "Explore")
            tabItem(tab: .report,  icon: "chart.bar.fill", label: "Report")
        }
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white.opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.white, lineWidth: 1)
                )
        )
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    private func tabItem(tab: HomeTab, icon: String, label: String) -> some View {
        let isActive = selectedTab == tab
        return Button(action: { selectedTab = tab }) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(isActive ? AppColor.Brand.primary : AppColor.textTertiary)

                Text(label)
                    .font(isActive
                          ? AppFont.custom(size: 12, weight: .bold,   relativeTo: .caption)
                          : AppFont.custom(size: 12, weight: .medium, relativeTo: .caption))
                    .foregroundStyle(isActive ? AppColor.Brand.primary : AppColor.textTertiary)
            }
            .frame(width: 70, height: 75)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var homeIndicator: some View {
        HStack {
            RoundedRectangle(cornerRadius: 100)
                .fill(AppColor.textTertiary)
                .frame(width: 139, height: 5)
        }
        .frame(height: 33)
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    VStack {
        Spacer()
        HomeTabBarView(selectedTab: .constant(.home))
    }
    .background(AppColor.Brand.primary50)
}
