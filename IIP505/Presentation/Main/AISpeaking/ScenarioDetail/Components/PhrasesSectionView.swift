import SwiftUI

struct PhraseItemView: View {
    let phrase: PracticePhrase

    var body: some View {
        GlassContainer(
            padding: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12),
            cornerRadius: 12,
            color: Color(hex: "303030").opacity(0.4)
        ) {
            HStack(alignment: .center, spacing: 12) {
                SpeakerButton(action: {})

                VStack(alignment: .leading, spacing: 4) {
                    buildHighlightedText(phrase.english, highlights: phrase.highlightedParts)
                        .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .body))

                    Text(phrase.vietnamese)
                        .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                        .foregroundStyle(AppColor.textTertiary)
                }
                
                Spacer()
            }
        }
    }

    private func buildHighlightedText(_ text: String, highlights: [String]) -> Text {
        var result = Text("")
        var remaining = text

        while !remaining.isEmpty {
            var foundHighlight = false
            for highlight in highlights {
                if remaining.hasPrefix(highlight) {
                    result = result + Text(highlight)
                        .foregroundStyle(Color(hex: "7AC7FF"))
                    remaining = String(remaining.dropFirst(highlight.count))
                    foundHighlight = true
                    break
                }
            }
            if !foundHighlight {
                let nextChar = String(remaining.removeFirst())
                result = result + Text(nextChar)
                    .foregroundStyle(.white)
            }
        }

        return result
    }
}

struct PhrasesSectionView: View {
    let phrases: [PracticePhrase]
    var onPhraseTap: ((PracticePhrase) -> Void)?

    var body: some View {
        GlassContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Phrases")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)
                
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(phrases) { phrase in
                        PhraseItemView(phrase: phrase)
                            .onTapGesture {
                                onPhraseTap?(phrase)
                            }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    let phrases: [PracticePhrase] = [
        PracticePhrase(
            english: "Hi, I'm [name] — nice to meet you!",
            highlightedParts: ["[name]"],
            vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
            examples: []
        ),
        PracticePhrase(
            english: "I'm originally from [place].",
            highlightedParts: ["[place]"],
            vietnamese: "Mình đến từ [nơi].",
            examples: []
        ),
        PracticePhrase(
            english: "How long have you been with [company]?",
            highlightedParts: ["[company]"],
            vietnamese: "Bạn đã làm việc ở [công ty] bao lâu rồi?",
            examples: []
        ),
    ]

    return ZStack {
        Color(hex: "1B2A3A").ignoresSafeArea()

        PhrasesSectionView(
            phrases: phrases,
            onPhraseTap: { _ in }
        )
        .padding(.horizontal, 20)
    }
}

#Preview {
    let phrases: [PracticePhrase] = [
        PracticePhrase(
            english: "Hi, I'm [name] — nice to meet you!",
            highlightedParts: ["[name]"],
            vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
            examples: []
        ),
        PracticePhrase(
            english: "I'm originally from [place].",
            highlightedParts: ["[place]"],
            vietnamese: "Mình đến từ [nơi].",
            examples: []
        ),
        PracticePhrase(
            english: "How long have you been with [company]?",
            highlightedParts: ["[company]"],
            vietnamese: "Bạn đã làm việc ở [công ty] bao lâu rồi?",
            examples: []
        ),
    ]

    return ZStack {
        Color(hex: "1B2A3A").ignoresSafeArea()

        PhrasesSectionView(
            phrases: phrases,
            onPhraseTap: { _ in }
        )
        .padding(.horizontal, 20)
    }
}
