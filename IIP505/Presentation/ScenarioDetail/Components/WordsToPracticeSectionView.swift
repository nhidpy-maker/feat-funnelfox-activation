import SwiftUI

struct WordsToPracticeSectionView: View {
    let words: [PracticeWord]

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "text.book.closed.fill",
                iconColor: Color(hex: "#119D6A"),
                iconBackground: Color(hex: "#E8F8F0"),
                title: "Words to practice"
            )

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(words) { word in
                    WordChipView(word: word)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
