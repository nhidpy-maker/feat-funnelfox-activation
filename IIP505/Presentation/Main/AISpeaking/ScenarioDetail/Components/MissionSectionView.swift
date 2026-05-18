import SwiftUI

struct MissionSectionView: View {
    let missions: [String]

    var body: some View {
        GlassContainer {
            VStack(alignment: .leading, spacing: 10) {
                Text("Mision")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .padding(.bottom, 2)
                
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(missions.enumerated()), id: \.offset) { _, mission in
                        HStack(alignment: .center, spacing: 8) {
                            Image("ic_mission_check")
                                .resizable()
                                .frame(width: 20, height: 20)
                            
                            Text(mission)
                                .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    MissionSectionView(missions: [
        "Introduce your name and your role",
        "Say one thing about where you're from or your background",
        "Ask Jamie at least one question back"
    ])
}
