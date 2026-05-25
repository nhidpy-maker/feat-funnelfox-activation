import SwiftUI

struct PhraseItemView: View {
    let phrase: LessonPhrase
    let onSpeakerTap: () -> Void
    let onContentTap: () -> Void

    var body: some View {
        GlassContainer(
            padding: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12),
            cornerRadius: 12,
            color: Color(hex: "303030").opacity(0.4)
        ) {
            HStack(alignment: .center, spacing: 12) {
                SpeakerButton(action: onSpeakerTap)

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(phrase.text)
                            .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .body))
                            .foregroundStyle(.white)

                        if let meaning = phrase.meaningNative {
                            Text(meaning)
                                .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                                .foregroundStyle(AppColor.textTertiary)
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

struct PhrasesSectionView: View {
    let phrases: [LessonPhrase]
    var onPhraseTap: ((LessonPhrase) -> Void)?
    var onSpeakerTap: ((LessonPhrase) -> Void)?

    var body: some View {
        GlassContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Phrases")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(phrases) { phrase in
                        PhraseItemView(
                            phrase: phrase,
                            onSpeakerTap: { onSpeakerTap?(phrase) },
                            onContentTap: { onPhraseTap?(phrase) }
                        )
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    ZStack {
        Color(hex: "1B2A3A").ignoresSafeArea()

        PhrasesSectionView(
            phrases: [
                LessonPhrase(id: "p1", text: "Hi, I'm [name] — nice to meet you!", meaningNative: "Chào bạn, mình là [tên] — rất vui được gặp bạn!", audioUrl: nil, order: 1),
                LessonPhrase(id: "p2", text: "I'm originally from [place].", meaningNative: "Mình đến từ [nơi].", audioUrl: nil, order: 2)
            ],
            onPhraseTap: { _ in },
            onSpeakerTap: { _ in }
        )
        .padding(.horizontal, 20)
    }
}
