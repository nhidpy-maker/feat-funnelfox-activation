import SwiftUI

struct WordsToPracticeSectionView: View {
    let words: [LessonVocabulary]
    var onWordTap: ((LessonVocabulary) -> Void)?
    var onSpeakerTap: ((LessonVocabulary) -> Void)?

    private let rows = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        GlassContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Words")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHGrid(rows: rows, spacing: 8) {
                        ForEach(words) { word in
                            WordChipView(
                                word: word,
                                speakerClick: { onSpeakerTap?(word) },
                                onContentTap: { onWordTap?(word) }
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
