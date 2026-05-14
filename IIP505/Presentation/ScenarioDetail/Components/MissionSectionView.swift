import SwiftUI

struct MissionSectionView: View {
    let missions: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                icon: "ic_mission",
                title: "Mission"
            )

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(missions.enumerated()), id: \.offset) { _, mission in
                    HStack(alignment: .center, spacing: 8) {
                        Image("ic_mission_check")
                            .resizable()
                            .frame(width: 20, height: 20)

                        Text(mission)
                            .font(AppFont.custom(size: 14, weight: .regular, relativeTo: .body))
                            .foregroundStyle(Color(hex: "2D2D2D"))
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
