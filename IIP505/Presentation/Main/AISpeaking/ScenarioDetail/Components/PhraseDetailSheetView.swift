import SwiftUI

struct PhraseDetailSheetView: View {
    let phrase: LessonPhrase
    let onSpeakerTap: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(phrase.text)
                    .font(AppFont.custom(size: 18, weight: .bold, relativeTo: .title2))
                    .foregroundStyle(Color(hex: "0A0A0A"))
                
                if let meaning = phrase.meaningNative {
                    Text(meaning)
                        .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .caption))
                        .foregroundStyle(Color(hex: "717171"))
                        .padding(.top, 4)
                }
            }
            
            Spacer(minLength: 8)

            SpeakerButton(action: onSpeakerTap)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 20)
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
}
