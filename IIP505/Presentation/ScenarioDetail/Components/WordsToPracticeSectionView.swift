import SwiftUI

struct WordsToPracticeSectionView: View {
    let words: [PracticeWord]
    var onWordTap: ((PracticeWord) -> Void)?

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "ic_dictionary",
                title: "Words to practice"
            )

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(words) { word in
                    WordChipView(
                        word: word,
                        speakerClick: {}
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture {
                        onWordTap?(word)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
