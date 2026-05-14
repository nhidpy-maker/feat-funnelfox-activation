//
//  QuizView.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import SwiftUI

struct QuizView: View {
    @State private var viewModel: QuizViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: QuizViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            backgroundLayer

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

            VStack(spacing: 0) {
                headerBlock

                Spacer()

                if viewModel.isShowDot, let question = viewModel.currentQuestion {
                    answerArea(for: question)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 57)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            QuizProgressBar(
                isShowDot: viewModel.isShowDot,
                total: viewModel.totalQuestions,
                currentIndex: viewModel.currentIndex,
                timeText: viewModel.formattedTime,
                timeProgress: viewModel.timeProgress,
                onClose: { dismiss() }
            )

            if viewModel.isShowDot {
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
                .init(color: .clear,              location: 1.0)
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
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .scaledToFit()

            LinearGradient(
                colors: [Color.black.opacity(0.6), .clear, Color.black.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    private var introTextBlock: some View {
        Text("That's a wrap on the roleplay! Now let's see how you did.")
            .font(AppFont.custom(size: 20, weight: .medium, relativeTo: .title3))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .shadow(color: .black.opacity(0.35), radius: 24, y: 2)
    }

    @ViewBuilder
    private var feedbackBlock: some View {
        switch viewModel.answerState {
        case .none:
            if let question = viewModel.currentQuestion, let prompt = question.prompt {
                Text(prompt)
                    .font(AppFont.custom(size: 20, weight: .medium, relativeTo: .title3))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .shadow(color: .black.opacity(0.35), radius: 24, y: 2)
            }
        case .correct:
            statusBlock(
                iconColor: AppColor.Quiz.correctAccent,
                label: "Correct",
                detail: viewModel.currentQuestion.map { "Nice! \"\($0.word)\" means \"\(correctText(of: $0))\"" }
            )
        case .incorrect:
            statusBlock(
                iconColor: AppColor.Quiz.incorrectLabel,
                label: "Incorrect",
                detail: viewModel.currentQuestion.map { question in
                    let correct = correctText(of: question)
                    return "Almost! The word \"\(question.word)\" means \"\(correct)\""
                }
            )
        }
    }

    @ViewBuilder
    private func statusBlock(iconColor: Color, label: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: label == "Correct" ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(iconColor)
                Text(label)
                    .font(AppFont.custom(size: 18, weight: .medium, relativeTo: .headline))
                    .foregroundStyle(iconColor)
            }
            if let detail {
                Text(detail)
                    .font(AppFont.custom(size: 20, weight: .medium, relativeTo: .title3))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 24, y: 2)
    }

    private func correctText(of question: Quiz) -> String {
        question.options.first(where: { $0.id == question.correctOptionId })?.text ?? ""
    }

    @ViewBuilder
    private func answerArea(for question: Quiz) -> some View {
        switch question.type {
        case .listenPickMeaning:
            optionsGrid(for: question)
        case .speakTheTarget, .makeSentences:
            micButton
        }
    }
    
    
    private var micButton: some View {
        let bg: Color = viewModel.isHoldingMic
            ? Color(hex: "3EEF5C")
            : Color(hex: "3EA5EF")

        return ShadowedButton(
            background: bg,
            cornerRadius: 40,
            onPressingChanged: { isPressing in
                if isPressing {
                    viewModel.micPressDown()
                } else {
                    viewModel.micPressUp()
                }
            }
        ) {
            Image("ic_micro")
        }
    }

    @ViewBuilder
    private func optionsGrid(for question: Quiz) -> some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 10
        ) {
            ForEach(question.options) { option in
                QuizItem(
                    text: option.text,
                    style: style(for: option, in: question),
                    action: { viewModel.selectOption(option.id) }
                )
            }
        }
    }

    private func style(for option: QuizOption, in question: Quiz) -> QuizItem.Style {
        switch viewModel.answerState {
        case .none:
            return .default
        case .correct, .incorrect:
            if option.id == question.correctOptionId { return .correct }
            if option.id == viewModel.selectedOptionId { return .incorrect }
            return .default
        }
    }
}

#Preview {
    QuizView(viewModel: QuizViewModel(
        questions: Quiz.previewSamples,
        introAudio: nil,
        audioPlayer: SilentAudioPlayer()
    ))
}
