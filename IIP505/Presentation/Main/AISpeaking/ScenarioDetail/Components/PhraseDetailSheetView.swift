import SwiftUI

struct PhraseDetailSheetView: View {
    let phrase: LessonPhrase
    let onSpeakerTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            dragIndicator

            phraseHeader
                .padding(.top, 12)
                .padding(.horizontal, 20)

            if let meaning = phrase.meaningNative {
                Text(meaning)
                    .font(AppFont.custom(size: 13, weight: .regular, relativeTo: .caption))
                    .foregroundStyle(AppColor.textTertiary)
                    .padding(.top, 4)
                    .padding(.horizontal, 20)
            }

            Spacer().frame(height: 32)
        }
    }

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

    private var phraseHeader: some View {
        HStack(alignment: .top) {
            Text(phrase.text)
                .font(AppFont.custom(size: 20, weight: .bold, relativeTo: .title2))
                .foregroundStyle(AppColor.textPrimary)

            Spacer()

            SpeakerButton(action: onSpeakerTap)
        }
    }
}
