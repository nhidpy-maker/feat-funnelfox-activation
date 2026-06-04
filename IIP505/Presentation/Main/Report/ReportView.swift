//
//  ReportView.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import FactoryKit
import SwiftUI

struct ReportView: View {
    @Injected(\.paywallGate) private var paywallGate
    @Injected(\.networkMonitor) private var networkMonitor
    @State private var viewModel = Container.shared.reportViewModel()
    let onSetting: () -> Void
    @Environment(ToastManager.self) private var toast

    @State private var isQualityPeriodDropdownExpanded = false
    @State private var isWeeklyPeriodDropdownExpanded = false

    private let screenHeight = windowHeight()

    var body: some View {
        VStack {
                BaseTopBar(
                    title: "Report",
                    leading: { SettingNavigationButton(onTap: onSetting) }
                )

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {

                        ProfileSummary(
                            user: viewModel.user,
                            lScore: viewModel.lScore,
                            onTargetUpdate: { goal, cefr, weeks in
                                paywallGate.show(.retargetReportClick) { isPremium, _ in
                                    guard isPremium else { return }
                                    Task {
                                        await viewModel.updateTarget(
                                            goal: goal,
                                            targetCEFR: cefr,
                                            deadlineWeeks: weeks
                                        )
                                    }
                                }
                            }
                        )

                        LearningCardView(card: viewModel.cardType, onTap: {
                            paywallGate.show(.bannerReportClick)
                        })

                        skillsSection

                        Group {
                            switch viewModel.qualityChartHolder.loadPhase {
                            case .initial:
                                ChartLoadingView()
                            case .loaded:
                                if viewModel.qualityChartHolder.isLoading {
                                    ChartLoadingView()
                                } else {
                                    QualityScoreChart(
                                        data: viewModel.qualityChartHolder.data
                                    )
                                }
                            case .failed(let msg):
                                ChartErrorView(message: msg) {
                                    Task {
                                        await viewModel.qualityChartHolder
                                            .retry()
                                    }
                                }
                            }
                        }
                        .animation(
                            .easeInOut(duration: 0.2),
                            value: viewModel.qualityChartHolder.isLoading
                        )
                        .overlay(alignment: .topTrailing) {
                            VStack(alignment: .trailing, spacing: 4) {
                                PeriodPickerButton(
                                    title: viewModel.qualityChartHolder.period
                                        .rawValue,
                                    isEnabled: viewModel.qualityChartHolder
                                        .loadPhase == .loaded
                                        && !viewModel.qualityChartHolder
                                            .isLoading
                                ) {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        isWeeklyPeriodDropdownExpanded = false
                                        isQualityPeriodDropdownExpanded.toggle()
                                    }
                                }

                                if isQualityPeriodDropdownExpanded {
                                    ChartPeriodDropdown(
                                        selected: viewModel.qualityChartHolder
                                            .period,
                                        onSelect: { period in
                                            withAnimation(
                                                .easeInOut(duration: 0.18)
                                            ) {
                                                isQualityPeriodDropdownExpanded =
                                                    false
                                            }
                                            Task {
                                                await viewModel
                                                    .qualityChartHolder
                                                    .selectPeriod(period)
                                            }
                                        }
                                    )
                                    .transition(
                                        .opacity.combined(
                                            with: .scale(
                                                scale: 0.95,
                                                anchor: .topTrailing
                                            )
                                        )
                                    )
                                }
                            }
                            .padding(.top, 12)
                            .padding(.trailing, 12)
                            .zIndex(1)
                        }

                        Group {
                            switch viewModel.weeklyChartHolder.loadPhase {
                            case .initial:
                                ChartLoadingView()
                            case .loaded:
                                if viewModel.weeklyChartHolder.isLoading {
                                    ChartLoadingView()
                                } else {
                                    weeklyActivityCard
                                }
                            case .failed(let msg):
                                ChartErrorView(message: msg) {
                                    Task {
                                        await viewModel.weeklyChartHolder
                                            .retry()
                                    }
                                }
                            }
                        }
                        .animation(
                            .easeInOut(duration: 0.25),
                            value: viewModel.weeklyChartHolder.isLoading
                        )
                        .overlay(alignment: .topTrailing) {
                            VStack(alignment: .trailing, spacing: 4) {
                                PeriodPickerButton(
                                    title: viewModel.weeklyChartHolder.period
                                        .rawValue,
                                    isEnabled: viewModel.weeklyChartHolder
                                        .loadPhase == .loaded
                                        && !viewModel.weeklyChartHolder
                                            .isLoading
                                ) {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        isQualityPeriodDropdownExpanded = false
                                        isWeeklyPeriodDropdownExpanded.toggle()
                                    }
                                }

                                if isWeeklyPeriodDropdownExpanded {
                                    ChartPeriodDropdown(
                                        selected: viewModel.weeklyChartHolder
                                            .period,
                                        onSelect: { period in
                                            withAnimation(
                                                .easeInOut(duration: 0.18)
                                            ) {
                                                isWeeklyPeriodDropdownExpanded =
                                                    false
                                            }
                                            Task {
                                                await viewModel
                                                    .weeklyChartHolder
                                                    .selectPeriod(period)
                                            }
                                        }
                                    )
                                    .transition(
                                        .opacity.combined(
                                            with: .scale(
                                                scale: 0.95,
                                                anchor: .topTrailing
                                            )
                                        )
                                    )
                                }
                            }
                            .padding(.top, 12)
                            .padding(.trailing, 12)
                            .zIndex(1)
                        }

                        Spacer().frame(height: screenHeight * 0.2)
                    }
                }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        )
        .task { await viewModel.loadReport() }
        .onChange(of: viewModel.updateTargetError) { _, msg in
            guard let msg else { return }
            toast.show(.init(message: msg, type: .error))
            viewModel.clearUpdateTargetError()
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
                    Task { await viewModel.loadReport() }
                },
                onBackToHome: {}
            )
        }
    }

    @ViewBuilder
    private func skillsCard<Content: View>(@ViewBuilder content: () -> Content)
        -> some View
    {
        content()
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color(hex: "EFEFEF").opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 30).stroke(
                    LinearGradient(
                        colors: [
                            .white, .white.opacity(0), .white.opacity(0.5),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 2
                )
            )
    }

    @ViewBuilder
    private var skillsSection: some View {
        if viewModel.isDashboardLoading {
            ChartLoadingView()
        } else if viewModel.dashboardError != nil {
            ChartErrorView(message: "Couldn't load skill data") {
                Task { await viewModel.loadReport() }
            }
        } else {
            skillsCard { SkillProgressListView(skills: viewModel.skills) }
        }
    }

    private var weeklyActivityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weekly Activity")
                    .font(
                        AppFont.custom(
                            size: 16,
                            weight: .bold,
                            relativeTo: .headline
                        )
                    )
                    .foregroundStyle(Color(hex: "#202020"))
                    .kerning(-0.4)
                Spacer(minLength: 8)
            }
            WeeklyBarChart(data: viewModel.weeklyChartHolder.data)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.4))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                stops: [
                                    .init(color: .white, location: 0.0),
                                    .init(
                                        color: .white.opacity(0.0),
                                        location: 0.5
                                    ),
                                    .init(color: .white, location: 1.0),
                                ],
                                startPoint: .topTrailing,
                                endPoint: .bottomLeading
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(
                    color: Color.black.opacity(0.05),
                    radius: 14,
                    x: 0,
                    y: 4
                )
        )
    }
}

#Preview {
    ReportView(onSetting: {})
}
