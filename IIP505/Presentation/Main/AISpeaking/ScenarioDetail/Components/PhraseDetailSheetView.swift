import SwiftUI

struct PhraseDetailSheetView: View {
    let phrase: PracticePhrase
    let onSpeakerTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Drag indicator
            dragIndicator

            // Phrase header
            phraseHeader
                .padding(.top, 12)
                .padding(.horizontal, 20)

            // Vietnamese translation
            Text(phrase.vietnamese)
                .font(AppFont.custom(size: 13, weight: .regular, relativeTo: .caption))
                .foregroundStyle(AppColor.textTertiary)
                .padding(.top, 4)
                .padding(.horizontal, 20)

            // Examples
            if !phrase.examples.isEmpty {
                examplesSection
                    .padding(.top, 20)
                    .padding(.horizontal, 20)
            }

            Spacer().frame(height: 32)
        }
    }

    // MARK: - Drag Indicator

    private var dragIndicator: some View {
        HStack {
            Spacer()
            Capsule()
                .fill(Color.gray.opacity(0.4))
                .frame(width: 40, height: 4)
            Spacer()
        }
        .padding(.top, 12)
    }

    // MARK: - Phrase Header

    private var phraseHeader: some View {
        HStack(alignment: .top) {
            buildHighlightedText(phrase.english, highlights: phrase.highlightedParts)
                .font(AppFont.custom(size: 20, weight: .bold, relativeTo: .title2))

            Spacer()

            SpeakerButton(action: onSpeakerTap)
        }
    }

    // MARK: - Examples Section

    private var examplesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Examples:")
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .headline))
                .foregroundStyle(AppColor.textPrimary)

            VStack(spacing: 8) {
                ForEach(phrase.examples) { example in
                    phraseExampleCard(example)
                }
            }
        }
    }

    private func phraseExampleCard(_ example: PhraseExample) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            buildSingleHighlightText(example.english, highlight: example.highlightedWord)
                .font(AppFont.custom(size: 15, weight: .semibold, relativeTo: .body))

            buildSingleHighlightText(
                example.vietnamese + " " + example.highlightedVietnamese,
                highlight: example.highlightedVietnamese
            )
            .font(AppFont.custom(size: 13, weight: .regular, relativeTo: .caption))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(hex: "#F2F4F7"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Text Highlighting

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

    private func buildSingleHighlightText(_ text: String, highlight: String) -> Text {
        guard !highlight.isEmpty, let range = text.range(of: highlight) else {
            return Text(text).foregroundStyle(AppColor.textPrimary)
        }

        let before = String(text[text.startIndex..<range.lowerBound])
        let match = String(text[range])
        let after = String(text[range.upperBound..<text.endIndex])

        return Text(before).foregroundStyle(AppColor.textPrimary)
            + Text(match).foregroundStyle(AppColor.Brand.primary)
            + Text(after).foregroundStyle(AppColor.textPrimary)
    }
}
