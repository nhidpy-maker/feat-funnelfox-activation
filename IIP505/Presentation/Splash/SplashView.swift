import SwiftUI

struct SplashView: View {
    private let backgroundHex: String = "#0088FF"
    private let heroAssetName: String = "Mascot"

    @State private var mascotScale: CGFloat = 0.85
    @State private var mascotOpacity: Double = 0
    @State private var tagOpacity: Double = 0

    var body: some View {
        ZStack {
            Color(hex: backgroundHex)
                .ignoresSafeArea()

            if let uiImage = UIImage(named: heroAssetName) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .ignoresSafeArea()
                    .opacity(mascotOpacity)
                VStack {
                    Spacer()
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(1.2)
                        .padding(.bottom, 60)
                }
            } else {
                RadialGradient(
                    colors: [Color.white.opacity(0.25), Color.clear],
                    center: .center,
                    startRadius: 40,
                    endRadius: 300
                )
                .ignoresSafeArea()
                
                mascot
                    .scaleEffect(mascotScale)
                    .opacity(mascotOpacity)
            }
            
            VStack {
                Spacer().frame(height: 88)
                madeByApero
                    .opacity(tagOpacity)
                Spacer()
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .scaleEffect(1.2)
                    .padding(.bottom, 60)
            }
        }
        .task { await runEntryAnimation() }
    }

    @MainActor
    private func runEntryAnimation() async {
        try? await Task.sleep(nanoseconds: 30_000_000)
        withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
            tagOpacity = 1
        }
        try? await Task.sleep(nanoseconds: 80_000_000)
        withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
            mascotScale = 1.0
            mascotOpacity = 1
        }
    }

    private var madeByApero: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Text("Made with")
                    .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Color.white.opacity(0.9))
                Image(systemName: "heart.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.white)
                Text("by")
                    .font(AppFont.custom(size: 14, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Color.white.opacity(0.9))
            }
            
            Image("ic_splash_apero")
        }
    }

    private var mascot: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 240, height: 240)
            Image(systemName: "person.fill")
                .font(.system(size: 140, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.95))
            Image(systemName: "bubble.right.fill")
                .font(.system(size: 36))
                .foregroundStyle(Color.white.opacity(0.85))
                .offset(x: 110, y: -90)
        }
    }
}

#Preview {
    SplashView()
}
