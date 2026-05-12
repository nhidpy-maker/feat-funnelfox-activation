import SwiftUI

struct WordDetailSheetView: View {
    let word: PracticeWord
    let onSpeakerTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Drag indicator
            dragIndicator

            // Word header
            wordHeader
                .padding(.top, 8)
                .padding(.horizontal, 20)

            // Part of speech
            Text(word.partOfSpeech)
                .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                .foregroundStyle(AppColor.textSecondary)
                .padding(.top, 4)
                .padding(.horizontal, 20)

            // Definition
            Text(word.definition)
                .font(AppFont.custom(size: 15, weight: .medium, relativeTo: .body))
                .foregroundStyle(AppColor.Brand.primary)
                .padding(.top, 12)
                .padding(.horizontal, 20)

            // Synonyms
            if !word.synonyms.isEmpty {
                synonymsSection
                    .padding(.top, 20)
                    .padding(.horizontal, 20)
            }

            // Examples
            if !word.examples.isEmpty {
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

    // MARK: - Word Header

    private var wordHeader: some View {
        HStack(alignment: .center) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(word.word.capitalized)
                    .font(AppFont.custom(size: 24, weight: .bold, relativeTo: .title))
                    .foregroundStyle(AppColor.textPrimary)

                Text(word.pronunciation)
                    .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                    .foregroundStyle(AppColor.textSecondary)
            }

            Spacer()

            SpeakerButton(action: onSpeakerTap)
        }
    }

    // MARK: - Synonyms Section

    private var synonymsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Synonyms")
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .headline))
                .foregroundStyle(AppColor.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(word.synonyms) { synonym in
                        synonymChip(synonym)
                    }
                }
            }
        }
    }

    private func synonymChip(_ synonym: WordSynonym) -> some View {
        VStack(spacing: 2) {
            Text(synonym.english)
                .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .body))
                .foregroundStyle(AppColor.textPrimary)
            Text(synonym.vietnamese)
                .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                .foregroundStyle(AppColor.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(hex: "#F2F4F7"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Examples Section

    private var examplesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Examples:")
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .headline))
                .foregroundStyle(AppColor.textPrimary)

            VStack(spacing: 8) {
                ForEach(word.examples) { example in
                    wordExampleCard(example)
                }
            }
        }
    }

    private func wordExampleCard(_ example: WordExample) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            buildHighlightedText(example.english, highlight: example.highlightedWord)
                .font(AppFont.custom(size: 15, weight: .semibold, relativeTo: .body))

            buildHighlightedText(example.vietnamese + " " + example.highlightedVietnamese, highlight: example.highlightedVietnamese)
                .font(AppFont.custom(size: 13, weight: .regular, relativeTo: .caption))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(hex: "#F2F4F7"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func buildHighlightedText(_ text: String, highlight: String) -> Text {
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
