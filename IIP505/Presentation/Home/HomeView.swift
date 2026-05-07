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

        ScrollView(
            .vertical,
            showsIndicators: false
        ) {
            VStack(spacing: 16) {
                LearningPathView(
                    items: viewModel.learningPath
                )
                PersonalizingBannerView()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 16) {
                HomeHeaderView(
                    streak: viewModel.streak,
                    isPro: viewModel.isPro
                )
                PersonalTargetCardView(
                    target: viewModel.personalTarget
                )
            }
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
        .background(
            Image(
                "home_bg"
            )
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        )
    }
}

#Preview {
    HomeView()
}
