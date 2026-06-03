import SwiftUI

struct MissionSectionView: View {
    let missions: [LessonMission]

    var body: some View {
        GlassContainer {
            VStack(alignment: .leading, spacing: 10) {
                Text("Mission")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .padding(.bottom, 2)

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(missions) { mission in
                        HStack(alignment: .center, spacing: 8) {
                            Image("ic_mission_check")
                                .resizable()
                                .frame(width: 20, height: 20)

                            Text(mission.title)
                                .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    MissionSectionView(missions: [
        LessonMission(id: "1", title: "Introduce your name and your role", intro: nil, order: 1),
        LessonMission(id: "2", title: "Say one thing about where you're from or your background", intro: nil, order: 2),
        LessonMission(id: "3", title: "Ask Jamie at least one question back", intro: nil, order: 3)
    ])
}
