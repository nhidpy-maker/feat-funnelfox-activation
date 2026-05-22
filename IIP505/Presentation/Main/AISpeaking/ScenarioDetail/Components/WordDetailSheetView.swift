import SwiftUI

struct WordDetailSheetView: View {
    let word: LessonVocabulary
    let onSpeakerTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            dragIndicator

            wordHeader
                .padding(.top, 8)
                .padding(.horizontal, 20)

            if let wordType = word.wordType {
                Text(wordType)
                    .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                    .foregroundStyle(AppColor.textSecondary)
                    .padding(.top, 4)
                    .padding(.horizontal, 20)
            }

            if let definition = word.definition {
                Text(definition)
                    .font(AppFont.custom(size: 15, weight: .medium, relativeTo: .body))
                    .foregroundStyle(AppColor.Brand.primary)
                    .padding(.top, 12)
                    .padding(.horizontal, 20)
            }

            if let definitionNative = word.definitionNative {
                Text(definitionNative)
                    .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                    .foregroundStyle(AppColor.textSecondary)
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

    private var wordHeader: some View {
        HStack(alignment: .center) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(word.display.capitalized)
                    .font(AppFont.custom(size: 24, weight: .bold, relativeTo: .title))
                    .foregroundStyle(AppColor.textPrimary)

                if let phonetic = word.phonetic {
                    Text(phonetic)
                        .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                        .foregroundStyle(AppColor.textSecondary)
                }
            }

            Spacer()

            SpeakerButton(action: onSpeakerTap)
        }
    }
}
