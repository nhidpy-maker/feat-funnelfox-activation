import SwiftUI

struct WordDetailSheetView: View {
    let word: LessonVocabulary
    let onSpeakerTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            wordHeader
                .padding(.top, 8)

            if let definition = word.definition {
                Text(definition)
                    .font(AppFont.custom(size: 16, weight: .medium, relativeTo: .body))
                    .foregroundStyle(Color(hex: "0A0A0A"))
            }

            if let definitionNative = word.definitionNative {
                Text(definitionNative)
                    .font(AppFont.custom(size: 16, weight: .medium, relativeTo: .body))
                    .foregroundStyle(Color(hex: "148BE1"))
            }

            Spacer().frame(height: 8)
        }
        .padding(.horizontal, 20)
    }

    private var wordHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(word.display.capitalized)
                        .font(AppFont.custom(size: 22, weight: .bold, relativeTo: .title))
                        .foregroundStyle(Color(hex: "0A0A0A"))

                    if let phonetic = word.phonetic {
                        Text(phonetic)
                            .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .body))
                            .foregroundStyle(Color(hex: "6A7078"))
                    }
                }
                
                if let wordType = word.wordType {
                    Text(wordType)
                        .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .body))
                        .foregroundStyle(Color(hex: "6A7078"))
                }
            }
            

            Spacer()

            SpeakerButton(action: onSpeakerTap)
        }
    }
}
