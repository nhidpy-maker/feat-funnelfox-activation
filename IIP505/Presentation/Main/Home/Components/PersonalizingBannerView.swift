import SwiftUI

struct PersonalizingBannerView: View {
    var onLearnMore: () -> Void

    var body: some View {
            HStack(alignment: .center, spacing: 12) {
                Image("ic_home_personalized")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 90, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading) {
                    Text("Personalizing for you")
                        .font(
                            AppFont.custom(
                                size: 16,
                                weight: .bold,
                                relativeTo: .headline
                            )
                        )
                        .foregroundStyle(AppColor.textPrimary)
                        .padding(.bottom, 4)

                    Text(
                        "Upcoming lessons change based on how you speak — not a fixed course"
                    )
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.textSecondary)
                    .padding(.bottom, 16)
                    
                    MainButton(action: { onLearnMore() }) {
                        Text("How we tailored your learning")
                            .font(AppFont.custom(size: 12, weight: .semibold, relativeTo: .title))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
    }
}

#Preview {
    PersonalizingBannerView(
        onLearnMore: {}
    )
}
