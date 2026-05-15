import SwiftUI

struct WordChipView: View {
    let word: PracticeWord
    let speakerClick: () -> Void

    private var levelColor: Color {
        switch word.level {
        case .beginner:     return Color(hex: "#119D6A")
        case .intermediate: return Color(hex: "#D49115")
        case .advanced:     return Color(hex: "#E85D3A")
        }
    }

    private var levelBackground: Color {
        switch word.level {
        case .beginner:     return Color(hex: "#E8F8F0")
        case .intermediate: return Color(hex: "#FFF8E5")
        case .advanced:     return Color(hex: "#FFEBE5")
        }
    }

    var body: some View {
        GlassContainer(
            padding: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12),
            cornerRadius: 12,
            color: Color(hex: "303030").opacity(0.4)
        ) {
            HStack(alignment: .center, spacing: 12) {
                SpeakerButton(
                    action: speakerClick
                )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(word.word)
                        .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Color(hex: "F6F6F6"))

                    Text(word.level.rawValue)
                        .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption2))
                        .foregroundStyle(Color(hex: "D0D0D0"))
                }
                
                Spacer()
            }
        }

    }
}

#Preview {
    let sample = PracticeWord(
        word: "catch up",
        level: .beginner,
        pronunciation: "/kætʃ ʌp/",
        partOfSpeech: "phrasal verb",
        definition: "to reach the same level as someone or something",
        synonyms: [],
        examples: []
    )

    return ZStack {
        Color(hex: "1B2A3A").ignoresSafeArea()

        VStack(spacing: 12) {
            WordChipView(word: sample, speakerClick: {})

            WordChipView(
                word: PracticeWord(
                    word: "intermediate",
                    level: .intermediate,
                    pronunciation: "",
                    partOfSpeech: "adj",
                    definition: "",
                    synonyms: [],
                    examples: []
                ),
                speakerClick: {}
            )

            WordChipView(
                word: PracticeWord(
                    word: "advanced",
                    level: .advanced,
                    pronunciation: "",
                    partOfSpeech: "adj",
                    definition: "",
                    synonyms: [],
                    examples: []
                ),
                speakerClick: {}
            )
        }
        .padding()
    }
}
