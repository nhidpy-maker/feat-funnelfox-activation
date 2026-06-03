import SwiftUI

struct SituationSectionView: View {
    let text: String

    var body: some View {
        GlassContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Situation")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)

                Text(text)
                    .font(AppFont.custom(size: 16, weight: .regular, relativeTo: .body))
                    .foregroundStyle(Color(hex: "EAEAEA"))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

#Preview {
    ZStack {
        Color.blue
        SituationSectionView(text: "You're starting a new job at a tech company in Singapore. It's 9am, Monday. You're standing by the coffee machine when your colleague — Jamie, a product manager — walks over and introduces themselves. You've never met before.")
    }
    
}
