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
        HStack(spacing: 8) {
            SpeakerButton(
                action: speakerClick
            )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(word.word)
                    .font(AppFont.custom(size: 13, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(AppColor.textPrimary)

                Text(word.level.rawValue)
                    .font(AppFont.custom(size: 10, weight: .regular, relativeTo: .caption2))
                    .foregroundStyle(levelColor)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(hex: "FFFFFF").opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    .red,
                    lineWidth: 1
                )
        )
    }
}
