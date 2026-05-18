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

    private var continueButtonTitle: String {
        switch viewModel.step {
        case .situation, .mission, .quickLook: return "Continue"
        case .summary: return "I'm ready — start now!"
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Image("bg_quiz")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

            GeometryReader { proxy in
                Image("img_robot")
                    .resizable()
                    .scaledToFit()
                    .frame(width: proxy.size.width * 0.70)
                    .position(
                        x: proxy.size.width / 2,
                        y: proxy.size.height * 0.65
                    )
            }

            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    VStack(spacing: 24) {
                        Text(viewModel.scenario.title)
                            .font(AppFont.custom(size: 28, weight: .bold, relativeTo: .largeTitle))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 100)

                        SituationSectionView(text: viewModel.scenario.situation)
                            .id(ScenarioStep.situation)

                        if viewModel.step != .situation {
                            MissionSectionView(missions: viewModel.scenario.missions)
                                .id(ScenarioStep.mission)
                        }

                        if viewModel.step == .quickLook {
                            Text("Almost ready! Want a quick look at this lession's words and phrases first?")
                                .font(AppFont.custom(size: 20, weight: .medium, relativeTo: .largeTitle))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(ScenarioStep.quickLook)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollDisabled(viewModel.step == .situation)
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .containerRelativeFrame(.vertical, count: 17, span: 8, spacing: 0)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: .black.opacity(0.3), location: 0.2),
                            .init(color: .black, location: 0.3),
                            .init(color: .black, location: 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .onChange(of: viewModel.step) { _, newStep in
                    withAnimation(.easeInOut(duration: 0.4)) {
                        proxy.scrollTo(newStep, anchor: .bottom)
                    }
                }
            }
            .opacity(viewModel.step == .summary ? 0 : 1)
            .allowsHitTesting(viewModel.step != .summary)

            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Good call! Here are your words and phrases today:")
                        .font(AppFont.custom(size: 20, weight: .medium, relativeTo: .title))
                        .foregroundStyle(.white)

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
                .padding(.horizontal, 20)
                .padding(.top, 80)
                .padding(.bottom, 120)
            }
            .scrollIndicators(.hidden)
            .opacity(viewModel.step == .summary ? 1 : 0)
            .allowsHitTesting(viewModel.step == .summary)

            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .ios26Button()
                .safeAreaPadding(.top)

                Spacer()
            }
            .padding(.horizontal, 20)
            .safeAreaPadding(.top)

            VStack {
                Spacer()

                MainButton(
                    action: {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            viewModel.continueButtonTapped()
                        }
                    }
                ) {
                    HStack(spacing: 10) {
                        Text(continueButtonTitle)
                            .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .headline))
                            .foregroundStyle(Color.white)

                        if viewModel.step != .summary {
                            Image(systemName: "arrow.forward")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                if viewModel.step == .quickLook {
                    SecondButton(action: {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            viewModel.beginStartingLesson()
                        }
                    }) {
                        Text("No, let's go!")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .safeAreaPadding(.bottom)

            if viewModel.isStartingLesson {
                LessonLoadingView()
                    .transition(.opacity)
                    .task {
                        try? await Task.sleep(for: .seconds(2))
                        onStartConversation()
                    }
            }
        }
        .dynamicHeightSheet(
            isPresented: Binding(
                get: { viewModel.activeSheet != nil },
                set: { newValue in
                    if !newValue { viewModel.dismissSheet() }
                }
            ),
            showsDragHandle: false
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
}

struct Ios26Button: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .padding(12)
                .glassEffect(.clear.interactive())
        } else {
            content
        }
    }
}


extension View {
    func ios26Button() -> some View {
        self.modifier(Ios26Button())
    }
}

#Preview {
    ScenarioDetailView(viewModel: ScenarioDetailViewModel(id: ""))
}
