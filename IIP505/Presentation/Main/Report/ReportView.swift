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
    @State private var viewModel = Container.shared.reportViewModel()
    let onSetting: () -> Void
    @Environment(ToastManager.self) private var toast

    @State private var showQualityPeriodPicker = false
    @State private var showWeeklyPeriodPicker  = false

    private let screenHeight = windowHeight()

    var body: some View {
        ZStack(alignment: .top) {
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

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

                        SkillProgressListView(skills: viewModel.skills)
                            .padding(20)
                            .background(
                                RoundedRectangle(cornerRadius: 30)
                                    .fill(Color(hex: "EFEFEF").opacity(0.5))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 30).stroke(
                                    LinearGradient(
                                        colors: [
                                            .white, .white.opacity(0),
                                            .white.opacity(0.5),
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    lineWidth: 2
                                )
                            )

                        QualityScoreChart(
                            data: viewModel.qualityChartHolder.data,
                            onPeriodTap: {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    showWeeklyPeriodPicker = false
                                    showQualityPeriodPicker.toggle()
                                }
                            }
                        )
                        .overlay {
                            if viewModel.qualityChartHolder.isLoading {
                                ChartLoadingOverlay()
                                    .transition(.opacity)
                            }
                        }
                        .animation(
                            .easeInOut(duration: 0.2),
                            value: viewModel.qualityChartHolder.isLoading
                        )
                        .overlay(alignment: .topTrailing) {
                            if showQualityPeriodPicker {
                                ChartPeriodDropdown(
                                    selected: viewModel.qualityChartHolder.period,
                                    onSelect: { period in
                                        withAnimation(.easeInOut(duration: 0.18)) {
                                            showQualityPeriodPicker = false
                                        }
                                        Task {
                                            await viewModel.qualityChartHolder.selectPeriod(period)
                                        }
                                    }
                                )
                                .padding(.top, 36)
                                .padding(.trailing, 12)
                                .transition(
                                    .opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing))
                                )
                                .zIndex(1)
                            }
                        }

                        weeklyActivityCard

                        Spacer().frame(height: screenHeight * 0.2)
                    }
                }
            }
            .safeAreaPadding(.top)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await viewModel.loadReport() }
        .onChange(of: viewModel.updateTargetError) { _, msg in
            guard let msg else { return }
            toast.show(.init(message: msg, type: .error))
            viewModel.clearUpdateTargetError()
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
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showQualityPeriodPicker = false
                        showWeeklyPeriodPicker.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(viewModel.weeklyChartHolder.period.rawValue)
                            .font(
                                AppFont.custom(
                                    size: 12,
                                    weight: .regular,
                                    relativeTo: .caption
                                )
                            )
                            .foregroundStyle(Color(hex: "#878787"))
                            .kerning(-0.4)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Color(hex: "#878787"))
                    }
                }
                .buttonStyle(.plain)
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
        .overlay {
            if viewModel.weeklyChartHolder.isLoading {
                ChartLoadingOverlay()
                    .transition(.opacity)
            }
        }
        .animation(
            .easeInOut(duration: 0.2),
            value: viewModel.weeklyChartHolder.isLoading
        )
        .overlay(alignment: .topTrailing) {
            if showWeeklyPeriodPicker {
                ChartPeriodDropdown(
                    selected: viewModel.weeklyChartHolder.period,
                    onSelect: { period in
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showWeeklyPeriodPicker = false
                        }
                        Task {
                            await viewModel.weeklyChartHolder.selectPeriod(period)
                        }
                    }
                )
                .padding(.top, 36)
                .padding(.trailing, 12)
                .transition(
                    .opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing))
                )
                .zIndex(1)
            }
        }
    }
}

#Preview {
    ReportView(onSetting: {})
}
