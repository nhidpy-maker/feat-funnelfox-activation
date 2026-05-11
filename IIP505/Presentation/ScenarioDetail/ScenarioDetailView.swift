import SwiftUI

struct ScenarioDetailView: View {
    @State private var viewModel: ScenarioDetailViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ScenarioDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Gradient background
            LinearGradient(
                colors: [
                    Color(hex: "#E8F4FD"),
                    Color(hex: "#F0F6FB"),
                    Color(hex: "#F8FAFE")
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    headerSection
                    contentSections
                }
                .padding(.bottom, 100)
            }

            bottomButton
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.startCountdown()
        }
        .onDisappear {
            viewModel.cancelAutoStart()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        ZStack(alignment: .top) {
            // Header image placeholder
            // TODO: Replace with actual scenario header image asset
            ZStack {
                LinearGradient(
                    colors: [
                        Color(hex: "#4A90D9"),
                        Color(hex: "#7AB8E8")
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Image(systemName: "person.and.background.dotted")
                    .font(.system(size: 60))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .frame(height: 220)
            .clipped()

            // Top controls overlay
            HStack {
                Button {
                    viewModel.dismiss()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(.black.opacity(0.4))
                        .clipShape(Circle())
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            // Auto-start banner
            if viewModel.isAutoStartEnabled {
                AutoStartBannerView(countdown: viewModel.autoStartCountdown)
                    .padding(.top, 56)
            }
        }
    }

    // MARK: - Content

    private var contentSections: some View {
        VStack(spacing: 0) {
            // Title
            Text(viewModel.scenario.title)
                .font(AppFont.custom(size: 22, weight: .bold, relativeTo: .title2))
                .foregroundStyle(AppColor.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, 20)
                .padding(.bottom, 16)
                .padding(.horizontal, 16)

            VStack(spacing: 12) {
                SituationSectionView(text: viewModel.scenario.situation)
                MissionSectionView(missions: viewModel.scenario.missions)
                WordsToPracticeSectionView(words: viewModel.scenario.wordsToPractice)
                PhrasesSectionView(phrases: viewModel.scenario.phrases)
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Bottom Button

    private var bottomButton: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [
                    Color(hex: "#F8FAFE").opacity(0),
                    Color(hex: "#F8FAFE")
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 20)

            MainButton(title: "Start Conversation") {
                viewModel.startConversation()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .background(Color(hex: "#F0F6FB"))
        }
    }
}

#Preview {
    ScenarioDetailView(viewModel: ScenarioDetailViewModel())
}
