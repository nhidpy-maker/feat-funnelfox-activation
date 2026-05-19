//
//  HomeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI
import FactoryKit

struct HomeView: View {
    @State private var viewModel = Container.shared.homeViewModel()
    @State private var showWelcomeBack = false
    @State private var showAdaptivePath = false
    @State private var sheetHeight: CGFloat = 0
    @Environment(Router<HomeRoute>.self) private var router

    var body: some View {
        ScrollView(
            .vertical,
            showsIndicators: false
        ) {
            switch viewModel.state {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            case .loaded(let items):
                LearningPathView(items: items) { item in
                    switch item.state {
                    case .current:
                        showWelcomeBack.toggle()
                    case .completed, .locked:
                        return
                    }
                }
            case .error(let message):
                Text(message)
                    .foregroundStyle(.secondary)
                    .padding(.top, 40)
            }

            Button("Start lesson") {
                router.push(.toScenarioDetail(id: "id"))
            }
            .padding(.top, 12)

            PersonalizingBannerView(
                onLearnMore: { showAdaptivePath.toggle() }
            )
            .padding(.top, 20)
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 16) {
                HomeHeaderView(
                    streak: viewModel.streak,
                    isPro: viewModel.isPro,
                    title: "Home"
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
        .ignoresSafeArea(edges: .bottom)
        .sheet(isPresented: $showWelcomeBack) {
            WelcomeBackSheetContent(
                onResume: {
                    showWelcomeBack = false
                    router.push(.toSpeaking(id: "id"))
                },
                onStartOver: {
                    showWelcomeBack = false
                    router.push(.toScenarioDetail(id: "id"))
                }
            )
            .presentationDragIndicator(.hidden)
            .presentationBackground(.white)
            .ios26BottomSheet(fraction: 0.38)
        }
        .dynamicHeightSheet(
            isPresented: $showAdaptivePath,
            title: "Adaptive Learning Path",
            subtitle: "Your lessons aren't fixed. They change based on how you actually speak"
        ) {
            AdaptiveLearningPathSheetContent()
                .presentationDragIndicator(.hidden)
                .presentationBackground(Color(red: 0.93, green: 0.95, blue: 0.97))
                .presentationCornerRadius(33.5)
        }
    }
}

#Preview {
    let router = Router<HomeRoute>()
    HomeView()
        .environment(router)
}
