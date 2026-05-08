//
//  HomeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()
    @State private var showWelcomeBack = false
    @State private var showAdaptivePath = false
    @State private var sheetHeight: CGFloat = 0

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
            
            MainButton(title: "Welcome Back") {
                showWelcomeBack = true
            }
            .padding(.horizontal, 16)

            OutlinedButton(title: "Adaptive Learning Path") {
                showAdaptivePath = true
            }
            .padding(.horizontal, 16)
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
//            HomeTabBarView(selectedTab: $viewModel.selectedTab)
        .ignoresSafeArea(edges: .bottom)
        .dynamicHeightSheet(isPresented: $showWelcomeBack) {
            WelcomeBackSheetContent()
                .presentationDragIndicator(.hidden)
                .presentationBackground(.white)
        }
        .dynamicHeightSheet(isPresented: $showAdaptivePath) {
            AdaptiveLearningPathSheetContent()
                .presentationDragIndicator(.hidden)
                .presentationBackground(Color(red: 0.93, green: 0.95, blue: 0.97))
        }
    }
}

#Preview {
    HomeView()
}
