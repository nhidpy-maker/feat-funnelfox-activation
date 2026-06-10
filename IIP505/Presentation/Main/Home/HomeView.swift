//
//  HomeView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import SwiftUI
import FactoryKit

struct HomeView: View {
    @Injected(\.paywallGate) private var paywallGate
    @Injected(\.networkMonitor) private var networkMonitor
    @State private var viewModel = Container.shared.homeViewModel()
    @State private var showAdaptivePath = false
    @State private var sheetHeight: CGFloat = 0
    @State private var isCurrentItemVisible = false
    @Environment(Router<HomeRoute>.self) private var router

    var body: some View {
        ScrollViewReader { proxy in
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
                        // Fetch lesson detail để đọc pendingScore rồi quyết định nhánh:
                        // tiếp tục chấm điểm (đã học xong nhưng chưa chấm) hay học mới.
                        let lessonId = item.id
                        Task {
                            guard let entry = await viewModel.resolveLessonEntry(id: lessonId) else { return }
                            switch entry {
                            case .newLesson(let id):
                                router.push(.toScenarioDetail(id: id))
                            case .resumeScoring(let conversationId):
                                router.push(.toSummary(conversationId: conversationId))
                            }
                        }
                    case .completed:
                        return
                    case .locked:
                        paywallGate.show(.lessonHomeClick)
                    }
                }
            case .error(let message):
                Text(message)
                    .foregroundStyle(.secondary)
                    .padding(.top, 40)
            }

            PersonalizingBannerView(
                onLearnMore: { showAdaptivePath.toggle() }
            )
            .padding(.top, 20)
            .padding(.bottom, 100)
        }
        .overlay(alignment: .bottom) {
            if case .loaded(let items) = viewModel.state,
               let currentItem = items.first(where: {
                   if case .current = $0.state { return true }
                   return false
               }),
               !isCurrentItemVisible {
                Button {
                    withAnimation {
                        proxy.scrollTo(currentItem.id, anchor: .center)
                    }
                } label: {
                    Label("Jump to current", systemImage: "arrow.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(hex: "3EA5EF"), in: Capsule())
                        .shadow(color: Color(hex: "0094FF").opacity(0.4), radius: 8, y: 8)
                }
                .padding(.bottom, 125)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 16) {
                HomeHeaderView(
                    streak: viewModel.streak,
                    isPro: viewModel.isPro,
                    title: "Home"
                )
                .background(.ultraThinMaterial)
                
                if let target = viewModel.weeklyTarget {
                    PersonalTargetCardView(
                        target: target.goal,
                        targetLessons: target.targetPerWeek,
                        completedLessons: target.completedThisWeek
                    )
                    .padding(.horizontal, 24)
                }
            }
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
        .baseBottomSheet(
            isPresented: Binding(
                get: { !networkMonitor.isConnected },
                set: { _ in }
            ),
            showDragHandler: false,
            interactiveDismissDisabled: true
        ) {
            NoInternetContent(
                onTryAgain: {
                    Task {
                        await viewModel.loadLessons()
                        await viewModel.loadWeeklyTarget()
                    }
                },
                onBackToHome: {}
            )
        }
        } // ScrollViewReader
        .coordinateSpace(name: "homeScroll")
        .overlay {
            if viewModel.isResolvingLesson {
                ZStack {
                    Color.black.opacity(0.15).ignoresSafeArea()
                    ProgressView()
                        .padding(20)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
                .transition(.opacity)
            }
        }
        .overlay(alignment: .top) {
            if let message = viewModel.resolveError {
                Text(message)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.75))
                    )
                    .padding(.top, 12)
                    .padding(.horizontal, 20)
                    .transition(.opacity)
                    .task {
                        try? await Task.sleep(nanoseconds: 3_000_000_000)
                        viewModel.dismissResolveError()
                    }
            }
        }
        .overlay {
            if let celebration = viewModel.currentCelebration {
                CheckpointCelebrationOverlay(celebration: celebration) {
                    viewModel.dismissCurrentCelebration()
                }
                .id(celebration.id)
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.currentCelebration)
        .onChange(of: router.path.isEmpty) { _, isEmpty in
            // Quay về Home từ Speaking/Quiz/Summary (stack rỗng) → refresh
            // Learning Path + Personal Target để reflect lesson vừa hoàn thành.
            // Không fire ở lần mount đầu (path đã rỗng sẵn) nên không double-load với init().
            guard isEmpty else { return }
            Task {
                await viewModel.loadLessons()
                await viewModel.loadWeeklyTarget()
            }
        }
        .onPreferenceChange(CurrentLessonFrameKey.self) { frame in
            let screenHeight = UIScreen.main.bounds.height
            // maxY is the bottomEdge of the LessonNode
            // minY is the topEdge of the LessonNode
            
            // below the top of the screen 170 unit adn above the screen height
            isCurrentItemVisible = frame.maxY > 0 && frame.minY < screenHeight
        }
    }
}

#Preview {
    let router = Router<HomeRoute>()
    HomeView()
        .environment(router)
}
