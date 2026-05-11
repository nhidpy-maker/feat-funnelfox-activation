import SwiftUI

struct MissionSectionView: View {
    let missions: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "flag.fill",
                iconColor: AppColor.Brand.primary,
                iconBackground: AppColor.Brand.primary50,
                title: "Mission"
            )

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(missions.enumerated()), id: \.offset) { _, mission in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(AppColor.Brand.primary300)
                            .padding(.top, 3)

                        Text(mission)
                            .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                            .foregroundStyle(AppColor.textSecondary)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
