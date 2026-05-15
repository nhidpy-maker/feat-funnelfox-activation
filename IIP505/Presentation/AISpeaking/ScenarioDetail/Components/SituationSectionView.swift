import SwiftUI

struct SituationSectionView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "ic_location",
                title: "Situation"
            )

            Text(text)
                .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                .foregroundStyle(AppColor.textSecondary)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
