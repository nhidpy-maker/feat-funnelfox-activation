import SwiftUI

struct AutoStartBannerView: View {
    let countdown: Int

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(.green)
                .frame(width: 8, height: 8)

            Text("Auto-start Conversation in \(countdown)")
                .font(AppFont.custom(size: 13, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.black.opacity(0.5))
        .clipShape(Capsule())
    }
}
