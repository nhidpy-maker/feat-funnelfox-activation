import SwiftUI

struct WordChipView: View {
    let word: LessonVocabulary
    let speakerClick: () -> Void
    let onContentTap: () -> Void

    var body: some View {
        GlassContainer(
            padding: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12),
            cornerRadius: 12,
            color: Color(hex: "303030").opacity(0.4)
        ) {
            HStack(alignment: .center, spacing: 12) {
                SpeakerButton(action: speakerClick)

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.display)
                            .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .footnote))
                            .foregroundStyle(Color(hex: "F6F6F6"))

                        if let wordType = word.wordType {
                            Text(wordType)
                                .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption2))
                                .foregroundStyle(Color(hex: "D0D0D0"))
                        }
                    }

                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture { onContentTap() }
            }
        }
    }
}

#Preview {
    ZStack {
        Color(hex: "1B2A3A").ignoresSafeArea()

        VStack(spacing: 12) {
            WordChipView(
                word: LessonVocabulary(id: "1", display: "catch up", wordType: "phrasal verb", definition: "to reach the same level as someone", phonetic: "/kætʃ ʌp/", order: 1),
                speakerClick: {},
                onContentTap: {}
            )
            WordChipView(
                word: LessonVocabulary(id: "2", display: "share", wordType: "verb", definition: "to use something together", phonetic: "/ʃer/", order: 2),
                speakerClick: {},
                onContentTap: {}
            )
        }
        .padding()
    }
}
