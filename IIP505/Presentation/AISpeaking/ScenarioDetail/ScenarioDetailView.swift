import SwiftUI

struct ScenarioDetailView: View {
    @State private var viewModel: ScenarioDetailViewModel
    @Environment(\.dismiss) private var dismiss
    private let onStartConversation: () -> Void

    init(
        viewModel: ScenarioDetailViewModel,
        onStartConversation: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onStartConversation = onStartConversation
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                headerSection
                contentSections
                bottomButton
            }
            .padding(.bottom, 100)
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.startCountdown()
        }
        .onDisappear {
            viewModel.cancelAutoStart()
        }
        .background(
            Image("home_bg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        )
        .ignoresSafeArea(edges: .bottom)
        .dynamicHeightSheet(
            isPresented: Binding(
                get: { viewModel.showSheet },
                set: { newValue in
                    if !newValue { viewModel.dismissSheet() }
                }
            )
        ) {
            Group {
                switch viewModel.activeSheet {
                case .wordDetail(let word):
                    WordDetailSheetView(word: word, onSpeakerTap: {})
                case .phraseDetail(let phrase):
                    PhraseDetailSheetView(phrase: phrase, onSpeakerTap: {})
                case .none:
                    EmptyView()
                }
            }
            .presentationDragIndicator(.hidden)
            .presentationBackground(.white)
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        ZStack(alignment: .top) {
            Image("airport-scenario-detail")
                .resizable()
                .scaledToFill()
                .frame(height: 220)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 0,
                        bottomLeadingRadius: 16,
                        bottomTrailingRadius: 16,
                        topTrailingRadius: 0,
                    )
                )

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
                VStack {
                    Spacer()

                    AutoStartButton(
                        timeRemaining: viewModel.autoStartCountdown,
                        totalTime: 5
                    )
                    .padding()
                }
            }
        }
    }

    // MARK: - Content

    private var contentSections: some View {
        VStack(spacing: 0) {
            // Title
            Text(viewModel.scenario.title)
                .font(
                    AppFont.custom(size: 22, weight: .bold, relativeTo: .title2)
                )
                .foregroundStyle(AppColor.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, 20)
                .padding(.bottom, 16)
                .padding(.horizontal, 16)

            VStack(spacing: 12) {
                Group {
                    SituationSectionView(text: viewModel.scenario.situation)
                    MissionSectionView(missions: viewModel.scenario.missions)
                    WordsToPracticeSectionView(
                        words: viewModel.scenario.wordsToPractice,
                        onWordTap: { word in
                            viewModel.showWordDetail(word)
                        }
                    )
                    PhrasesSectionView(
                        phrases: viewModel.scenario.phrases,
                        onPhraseTap: { phrase in
                            viewModel.showPhraseDetail(phrase)
                        }
                    )
                }
                .background(.white.opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    .white,
                                    .white.opacity(0),
                                    .white.opacity(0.5),
                                ],
                                startPoint: .topLeading,
                                endPoint: .topTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Bottom Button

    private var bottomButton: some View {
        MainButton(title: "Start Conversation") {
            viewModel.startConversation()
            onStartConversation()
        }
        .padding(16)
    }
}

#Preview {
    ScenarioDetailView(viewModel: ScenarioDetailViewModel())
}
