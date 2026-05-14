import SwiftUI

struct SectionHeaderView: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 8) {
            Image(icon)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)

            Text(title)
                .font(AppFont.custom(size: 16, weight: .bold, relativeTo: .headline))
                .foregroundStyle(AppColor.textPrimary)
        }
    }
}
