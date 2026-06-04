import FactoryKit
import SwiftUI

struct ScenarioDetailView: View {
    @State private var viewModel: ScenarioDetailViewModel
    @StateObject private var mascotController = Container.shared
        .mascotController()
    @Injected(\.networkMonitor) private var networkMonitor
    @Environment(\.scenePhase) private var scenePhase
    private let onBack: () -> Void
    private let onStartConversation: () -> Void
    private let onResumeScoring: (String) -> Void

    init(
        viewModel: ScenarioDetailViewModel,
        onBack: @escaping () -> Void = {},
        onStartConversation: @escaping () -> Void = {},
        onResumeScoring: @escaping (String) -> Void = { _ in }
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onBack = onBack
        self.onStartConversation = onStartConversation
        self.onResumeScoring = onResumeScoring
    }

    private var continueButtonTitle: String {
        switch viewModel.step {
        case .situation, .mission: return "Continue"
        case .quickLook: return "Yes, show me!!"
        case .summary:
            if let count = viewModel.autoStartCountdown {
                return "I'm ready — start now! (\(count))"
            }
            return "I'm ready — start now!"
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
                MascotGLBView(controller: mascotController)
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height,
                    )
                    .position(
                        x: proxy.size.width / 2,
                        y: proxy.size.height * 0.65
                    )
                    .allowsHitTesting(false)
            }

            if let detail = viewModel.detail {
                contentView(detail: detail)
            } else {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if viewModel.detail != nil {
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
                                .font(
                                    AppFont.custom(
                                        size: 16,
                                        weight: .bold,
                                        relativeTo: .headline
                                    )
                                )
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
            }

            if viewModel.isStartingLesson {
                LessonLoadingView()
                    .transition(.opacity)
                    .task {
                        try? await Task.sleep(for: .seconds(2))
                        onStartConversation()
                    }
            }
        }
        .overlay(alignment: .topLeading) {
            if !viewModel.isStartingLesson {
                Button {
                    onBack()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .safeAreaPadding(.top)
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in viewModel.resetIdleTimer() }
        )
        .task { await viewModel.loadDetail() }
        .onChange(of: viewModel.pendingScoreConversationId) { _, convId in
            // Lesson đã học xong nhưng chưa chấm điểm → vào thẳng màn chấm điểm.
            guard let convId else { return }
            onResumeScoring(convId)
        }
        .onDisappear { viewModel.onScreenDisappear() }
        .onChange(of: viewModel.isSpeaking) { _, speaking in
            mascotController.chatState = speaking ? "speaking" : "idle"
            if speaking {
                mascotController.startLipsync(
                    text: viewModel.currentSpeakingText,
                    audioPlayer: viewModel.audioPlayer
                )
            } else {
                mascotController.stopLipsync()
            }
        }
        .onChange(of: viewModel.currentSpeakingText) { _, text in
            guard viewModel.isSpeaking, !text.isEmpty else { return }
            mascotController.startLipsync(
                text: text,
                audioPlayer: viewModel.audioPlayer
            )
        }
        .onChange(of: viewModel.step) { _, newStep in
            switch newStep {
            case .mission: mascotController.pendingGesture = "nod_yes"
            case .quickLook:
                mascotController.pendingGesture = "head_tilt_curious"
            case .summary: mascotController.pendingGesture = "wave_greeting"
            case .situation: break
            }
        }
        .onChange(of: viewModel.isStartingLesson) { _, isStarting in
            if isStarting { mascotController.pendingGesture = "nod_yes" }
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                viewModel.onAppBackgrounded()
            case .active:
                viewModel.onAppForegrounded()
            case .inactive:
                break
            @unknown default:
                break
            }
        }
        .baseBottomSheet(
            isPresented: Binding(
                get: { viewModel.activeSheet != nil },
                set: { newValue in
                    if !newValue { viewModel.dismissSheet() }
                }
            ),
            showDragHandler: true
        ) {
            Group {
                switch viewModel.activeSheet {
                case .wordDetail(let word):
                    WordDetailSheetView(
                        word: word,
                        onSpeakerTap: {
                            viewModel.playWordAudio(word)
                        }
                    )
                case .phraseDetail(let phrase):
                    PhraseDetailSheetView(
                        phrase: phrase,
                        onSpeakerTap: {
                            viewModel.playPhraseAudio(phrase)
                        }
                    )
                case .none:
                    EmptyView()
                }
            }
        }
        .baseBottomSheet(
            isPresented: Binding(
                get: {
                    if case .error = viewModel.state { return true }
                    return false
                },
                set: { _ in }
            ),
            showDragHandler: false,
            interactiveDismissDisabled: true
        ) {
            NoLessonSheetContent(
                onTryAgain: {
                    Task { await viewModel.loadDetail() }
                },
                onBackToHome: {
                    onBack()
                }
            )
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
                    Task { await viewModel.loadDetail() }
                },
                onBackToHome: { onBack() }
            )
        }
    }

    @ViewBuilder
    private func contentView(detail: LessonDetail) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                VStack(spacing: 24) {
                    Text(detail.scenario.title)
                        .font(
                            AppFont.custom(
                                size: 28,
                                weight: .bold,
                                relativeTo: .largeTitle
                            )
                        )
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 100)

                    SituationSectionView(
                        text: detail.intro ?? detail.scenario.description ?? ""
                    )
                    .id(ScenarioStep.situation)

                    if viewModel.step != .situation {
                        MissionSectionView(missions: detail.missions)
                            .id(ScenarioStep.mission)
                    }

                    if viewModel.step == .quickLook,
                       let prompt = viewModel.prompt(for: .quickLook) {
                        Text(prompt)
                            .font(
                                AppFont.custom(
                                    size: 20,
                                    weight: .medium,
                                    relativeTo: .largeTitle
                                )
                            )
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(ScenarioStep.quickLook)
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.bottom)
            .containerRelativeFrame(.vertical, count: 20, span: 8, spacing: 0)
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
                if let prompt = viewModel.prompt(for: .summary) {
                    Text(prompt)
                        .font(
                            AppFont.custom(
                                size: 20,
                                weight: .medium,
                                relativeTo: .title
                            )
                        )
                        .foregroundStyle(.white)
                }

                WordsToPracticeSectionView(
                    words: detail.vocabulary,
                    onWordTap: { word in
                        viewModel.showWordDetail(word)
                    },
                    onSpeakerTap: { word in
                        viewModel.playWordAudio(word)
                    }
                )

                PhrasesSectionView(
                    phrases: detail.phrases,
                    onPhraseTap: { phrase in
                        viewModel.showPhraseDetail(phrase)
                    },
                    onSpeakerTap: { phrase in
                        viewModel.playPhraseAudio(phrase)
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
    ScenarioDetailView(
        viewModel: ScenarioDetailViewModel(
            id: "preview",
            getLessonDetailUseCase: GetLessonDetailUseCase(
                repository: PreviewLessonRepository()
            ),
            audioPlayer: SilentAudioPlayer()
        )
    )
}

private struct PreviewLessonRepository: LessonRepository {
    func fetchLessons() async throws -> [Lesson] { Lesson.previewSamples }
    func fetchLessonDetail(id: String, source: ConversationSource) async throws -> LessonDetail {
        LessonDetail(
            id: id,
            lessonRef: "lesson.001",
            intro:
                "You're starting a new job at a tech company. It's 9am, Monday. You're standing by the coffee machine when your colleague — Jamie, a product manager — walks over.",
            timeTalk: 300,
            timeQuiz: 150,
            scenario: LessonScenario(
                id: "scn-1",
                title: "First Day at the Office",
                description: "Your first day at a new company.",
                backgroundImageUrl: nil
            ),
            level: .a1,
            missions: [
                LessonMission(
                    id: "m1",
                    title: "Introduce your name",
                    intro: nil,
                    order: 1
                ),
                LessonMission(
                    id: "m2",
                    title: "Say one thing about",
                    intro: nil,
                    order: 2
                ),
                LessonMission(
                    id: "m3",
                    title: "Ask Jamie at least",
                    intro: nil,
                    order: 3
                ),
            ],
            vocabulary: [
                LessonVocabulary(
                    id: "v1",
                    display: "share",
                    wordType: "verb",
                    definition:
                        "to have or use something at the same time as someone else",
                    phonetic: "/ʃer/",
                    order: 1
                ),
                LessonVocabulary(
                    id: "v2",
                    display: "catch up",
                    wordType: "phrasal verb",
                    definition: "to reach the same level as someone",
                    phonetic: "/kætʃ ʌp/",
                    order: 2
                ),
            ],
            phrases: [
                LessonPhrase(
                    id: "p1",
                    text: "Hi, I'm [name] — nice to meet you!",
                    meaningNative:
                        "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    audioUrl: nil,
                    order: 1
                ),
                LessonPhrase(
                    id: "p2",
                    text: "I'm originally from [place].",
                    meaningNative: "Mình đến từ [nơi].",
                    audioUrl: nil,
                    order: 2
                ),
            ],
            questions: []
        )
    }
}
