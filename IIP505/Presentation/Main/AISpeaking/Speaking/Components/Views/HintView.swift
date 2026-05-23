//
//  TipView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

// Khung gợi ý
struct HintView: View {
    @Environment(SpeakingViewModel.self) private var viewModel

    var body: some View {
        Group {
            if viewModel.hintManager.isHintBubbleVisible {
                buble
            }
        }.animation(
            .easeInOut(duration: 0.3),
            value: viewModel.hintManager.isHintBubbleVisible
        )
    }

    // TODO: Xử lý hard string
    private static let ctaText = "What you should say?"

    private var displayText: String {
        viewModel.hintManager.hintContent ?? Self.ctaText
    }

    private var isCTAMode: Bool {
        viewModel.hintManager.hintContent == nil
    }

    private var buble: some View {
        LiquidGlassContainer(primaryColor: Color(hex: "D9D9D9")) {
            HStack {
                if isCTAMode {
                    Image("ic_hint")
                        .transition(.opacity.combined(with: .scale))
                }
                Text(displayText)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .truncationMode(.middle)
                    .contentTransition(.opacity)
            }
            .padding(.horizontal, 20)
            .animation(.easeInOut(duration: 0.3), value: isCTAMode)
        }
        .contentShape(Capsule())
        .onTapGesture { viewModel.didTapHintBubble() }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }
}

//#Preview("CTA mode") {
//    HintView(
//        content: nil,
//        isVisible: true,
//    )
//}
//
//#Preview("Hint mode") {
//    HintView(
//        content: "Try: Nice to meet you too, Jamie. I'm a developer.",
//        isVisible: true,
//        onTap: { print("dismiss") }
//    )
//}
//
//#Preview("Toggle") {
//    @Previewable @State var content: String? = nil
//
//    VStack(spacing: 40) {
//        HintView(
//            content: content,
//            isVisible: true,
//            onTap: {
//                content =
//                    (content == nil)
//                    ? "You could say: 'I work in marketing.'"
//                    : nil
//            }
//        )
//        Button(content == nil ? "Show hint" : "Show CTA") {
//            content =
//                (content == nil)
//                ? "You could say: 'I work in marketing.'"
//                : nil
//        }
//    }
//}
