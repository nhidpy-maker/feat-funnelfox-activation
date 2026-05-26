//
//  QuizView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import FactoryKit
import SwiftUI

struct QuizView: View {
    @State private var viewModel: QuizViewModel
    @StateObject private var mascotController = Container.shared
        .mascotController()
    @Injected(\.audioPlayer) private var audioPlayer
    @Environment(\.dismiss) private var dismiss
    private let onFinished: (() -> Void)?

    init(viewModel: QuizViewModel, onFinished: (() -> Void)? = nil) {
        _viewModel = State(initialValue: viewModel)
        self.onFinished = onFinished
    }

    var body: some View {
        ZStack {
            backgroundLayer

            MascotGLBView(controller: mascotController)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                headerBlock

                Spacer()

                if viewModel.phase == .question,
                    let question = viewModel.currentQuestion
                {
                    answerArea(for: question)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 57)
                } else if case .failed(let message) = viewModel.phase {
                    errorBlock(message: message)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 57)
                } else if viewModel.phase == .loading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .padding(.bottom, 80)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            viewModel.start()
            resetMascot()
        }
        .onDisappear {
            viewModel.stop()
            resetMascot()
        }
        .onChange(of: viewModel.phase) { _, newPhase in
            if newPhase == .finished {
                onFinished?()
            }
        }
        .onChange(of: viewModel.currentIndex) { _, _ in
            resetMascot()
        }
        .onChange(of: viewModel.answerState) { _, newState in
            applyAnswerReaction(newState)
        }
        .onChange(of: viewModel.isReadingQuestion) { _, isReading in
            if isReading, let prompt = viewModel.currentSpokenPrompt {
                mascotController.chatState = "speaking"
                mascotController.startLipsync(
                    text: prompt,
                    audioPlayer: audioPlayer
                )
            } else {
                mascotController.stopLipsync()
                mascotController.chatState = "idle"
            }
        }
    }

    private func resetMascot() {
        mascotController.stopLipsync()
        mascotController.pendingGesture = nil
        mascotController.heldEmotion = nil
        mascotController.chatState = "idle"
    }

    private func applyAnswerReaction(_ state: QuizAnswerState) {
        switch state {
        case .none:
            mascotController.heldEmotion = nil
            mascotController.pendingGesture = nil
        case .correct:
            mascotController.heldEmotion = "smile"
            mascotController.pendingGesture = "nod_yes"
        case .incorrect:
            mascotController.heldEmotion = "sad"
            mascotController.pendingGesture = "shake_no_soft"
        }
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            QuizProgressBar(
                isShowDot: viewModel.phase != .idle,
                total: viewModel.totalQuestions,
                currentIndex: viewModel.currentIndex,
                timeText: TimeFormatter.mmSS(seconds: viewModel.remainingSeconds),
                timeProgress: viewModel.timeProgress,
                onClose: { dismiss() }
            )

            if viewModel.phase != .idle {
                feedbackBlock
                    .padding(.horizontal, 24)
            } else {
                introTextBlock
                    .padding(.horizontal, 24)
            }
        }
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity)
        .background(headerBackdrop)
    }

    @ViewBuilder
    private var headerBackdrop: some View {
        let gradient = LinearGradient(
            stops: [
                .init(color: .black.opacity(0.6), location: 0.0),
                .init(color: .black.opacity(0.6), location: 0.251),
                .init(color: .clear, location: 1.0),
            ],
            startPoint: .top,
            endPoint: .bottom
        )

        ZStack {
            gradient
        }
        .allowsHitTesting(false)
    }

    private var backgroundLayer: some View {
        ZStack {
            AppColor.Quiz.backgroundBottom

            Image("bg_quiz")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            LinearGradient(
                colors: [
                    Color.black.opacity(0.6), .clear, Color.black.opacity(0.6),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    private var introTextBlock: some View {
        Text("That's a wrap on the roleplay! Now let's see how you did.")
            .font(
                AppFont.custom(size: 20, weight: .medium, relativeTo: .title3)
            )
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .shadow(color: .black.opacity(0.35), radius: 24, y: 2)
    }

    @ViewBuilder
    private var feedbackBlock: some View {
        switch viewModel.answerState {
        case .none:
            if let question = viewModel.currentQuestion,
                let prompt = question.prompt
            {
                VStack(alignment: .leading, spacing: 12) {
                    Text(prompt)
                        .font(
                            AppFont.custom(
                                size: 20,
                                weight: .medium,
                                relativeTo: .title3
                            )
                        )
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .shadow(color: .black.opacity(0.35), radius: 24, y: 2)

                    if question.type == .mcq,
                        viewModel.hasFinishedQuestionAudio
                    {
                        repeatButton
                    }
                }
            }
        case .correct:
            statusBlock(
                iconColor: AppColor.Quiz.correctAccent,
                iconName: "checkmark.circle.fill",
                label: "",
                detail: feedbackDetail()
            )
        case .incorrect:
            statusBlock(
                iconColor: AppColor.Quiz.incorrectLabel,
                iconName: "xmark.circle.fill",
                label: "Incorrect",
                detail: feedbackDetail()
            )
        }
    }

    private func feedbackDetail() -> String? {
        if let server = viewModel.lastEvaluation?.feedback, !server.isEmpty {
            return server
        }
        if let answer = viewModel.correctAnswerText {
            return "Correct answer: \(answer)"
        }
        return nil
    }

    @ViewBuilder
    private func statusBlock(
        iconColor: Color,
        iconName: String,
        label: String,
        detail: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: iconName)
                    .font(.system(size: 20))
                    .foregroundStyle(iconColor)
                Text(label)
                    .font(
                        AppFont.custom(
                            size: 18,
                            weight: .medium,
                            relativeTo: .headline
                        )
                    )
                    .foregroundStyle(iconColor)
            }
            if let detail {
                Text(detail)
                    .font(
                        AppFont.custom(
                            size: 20,
                            weight: .medium,
                            relativeTo: .title3
                        )
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 24, y: 2)
    }

    @ViewBuilder
    private func answerArea(for question: LessonQuestion) -> some View {
        switch question.type {
        case .mcq:
            optionsGrid(for: question)
        case .readAloud, .sentenceBuild:
            micButton
        }
    }

    private func errorBlock(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 36))
                .foregroundStyle(AppColor.Quiz.incorrectLabel)
            Text(message)
                .font(AppFont.callout)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
        }
    }

    private var repeatButton: some View {
        Button(action: { viewModel.replayQuestionAudio() }) {
            HStack(spacing: 4) {
                Image(systemName: "play.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.white)
                    .frame(width: 16, height: 16)
                Text("Repeat")
                    .font(
                        AppFont.custom(
                            size: 14,
                            weight: .regular,
                            relativeTo: .footnote
                        )
                    )
                    .tracking(-0.4)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background {
                Capsule()
                    .fill(
                        Color(red: 118 / 255, green: 118 / 255, blue: 118 / 255)
                            .opacity(0.6)
                    )
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .overlay {
                Capsule().stroke(.white, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
    }

    private var micButton: some View {
        let bg: Color =
            viewModel.isHoldingMic
            ? AppColor.Quiz.micActive
            : AppColor.Quiz.micIdle

        return ShadowedButton(
            background: bg,
            cornerRadius: 40,
            onClick: { viewModel.micPressDown() },
            onLongPress: {
                viewModel.micPressDown()
            },
            onLongPressRelease: {
                viewModel.micPressUp()
            }
        ) {
            Image("ic_micro")
        }
    }

    @ViewBuilder
    private func optionsGrid(for question: LessonQuestion) -> some View {
        let options = viewModel.currentMCQOptions
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
            ],
            spacing: 10
        ) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, text in
                QuizItem(
                    text: text,
                    style: style(forOptionAt: index, in: question),
                    action: { viewModel.selectOption(index) }
                )
            }
        }
    }

    private func style(forOptionAt index: Int, in question: LessonQuestion) -> QuizItem.Style {
        guard case .mcq(_, let correctIndex) = question.payload else { return .default }
        switch viewModel.answerState {
        case .none:
            return .default
        case .correct, .incorrect:
            if index == correctIndex { return .correct }
            if index == viewModel.selectedOptionIndex { return .incorrect }
            return .default
        }
    }
}

#Preview("Mascot only") {
    ZStack {
        Color.black.ignoresSafeArea()
        MascotGLBView(controller: MascotGLBController())
            .ignoresSafeArea()
    }
}
