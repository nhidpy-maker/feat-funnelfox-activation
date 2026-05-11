import SwiftUI

struct SectionHeaderView: View {
    let icon: String
    let iconColor: Color
    let iconBackground: Color
    let title: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(iconColor)
                .frame(width: 28, height: 28)
                .background(iconBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(title)
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .headline))
                .foregroundStyle(AppColor.textPrimary)
        }
    }
}
