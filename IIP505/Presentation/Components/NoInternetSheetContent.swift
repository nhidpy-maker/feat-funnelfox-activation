import SwiftUI

struct NoInternetSheetContent: View {
    let onTryAgain: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text("Lost Connection")
                .font(AppFont.custom(size: 20, weight: .bold, relativeTo: .title3))
                .foregroundStyle(Color(hex: "0A0A0A"))
                .padding(.vertical, 8)

            Text("We can't reach the internet right now. Your progress is safe — let's reconnect to keep going.")
                .font(AppFont.custom(size: 14, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Color(hex: "4A5565"))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 16)

            Image("ic_no_internet")
                .resizable()
                .scaledToFill()
                .frame(width: 188, height: 154)
                .padding(.vertical, 20)

            MainButton(action: onTryAgain) {
                Text("Try again")
                    .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
        }
        .interactiveDismissDisabled(true)
    }
}

#Preview {
    ZStack {
        Color(red: 0.93, green: 0.95, blue: 0.97).ignoresSafeArea()
        VStack {
            Spacer()
            NoInternetSheetContent(onTryAgain: { print("try again") })
                .background(.white)
                .presentationCornerRadius(33.5)
        }
    }
}
