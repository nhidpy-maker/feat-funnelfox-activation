//
//  HomeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            AppColor.Brand.primary50.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 16) {
                    HomeHeaderView(streak: viewModel.streak, isPro: viewModel.isPro)

                    PersonalTargetCardView(target: viewModel.personalTarget)

                    LearningPathView(items: viewModel.learningPath)

                    PersonalizingBannerView()
                }
                .padding(.bottom, 120)
            }

//            HomeTabBarView(selectedTab: $viewModel.selectedTab)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

#Preview {
    HomeView()
}
