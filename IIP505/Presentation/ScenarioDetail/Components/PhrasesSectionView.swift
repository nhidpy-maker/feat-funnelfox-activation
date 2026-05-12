import SwiftUI

struct PhraseItemView: View {
    let phrase: PracticePhrase

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            SpeakerButton(action: {})

            VStack(alignment: .leading, spacing: 4) {
                buildHighlightedText(phrase.english, highlights: phrase.highlightedParts)
                    .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .body))

                Text(phrase.vietnamese)
                    .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                    .foregroundStyle(AppColor.textTertiary)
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
                        .foregroundStyle(AppColor.Brand.primary)
                    remaining = String(remaining.dropFirst(highlight.count))
                    foundHighlight = true
                    break
                }
            }
            if !foundHighlight {
                let nextChar = String(remaining.removeFirst())
                result = result + Text(nextChar)
                    .foregroundStyle(AppColor.textPrimary)
            }
        }

        return result
    }
}

struct PhrasesSectionView: View {
    let phrases: [PracticePhrase]
    var onPhraseTap: ((PracticePhrase) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "ic_speech_message",
                title: "Phrases"
            )

            VStack(alignment: .leading, spacing: 14) {
                ForEach(phrases) { phrase in
                    PhraseItemView(phrase: phrase)
                        .onTapGesture {
                            onPhraseTap?(phrase)
                        }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
