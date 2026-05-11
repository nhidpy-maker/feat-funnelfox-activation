import SwiftUI

struct SituationSectionView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "location.fill",
                iconColor: Color(hex: "#E85D3A"),
                iconBackground: Color(hex: "#FFEBE5"),
                title: "Situation"
            )

            Text(text)
                .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                .foregroundStyle(AppColor.textSecondary)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
