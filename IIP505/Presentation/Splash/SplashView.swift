import SwiftUI

struct SplashView: View {
    var body: some View {
        ZStack {
            AppColor.Brand.primary50
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "graduationcap.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .foregroundStyle(.blue)

                ProgressView()
                    .tint(.blue)
            }
        }
    }
}

#Preview {
    SplashView()
}
