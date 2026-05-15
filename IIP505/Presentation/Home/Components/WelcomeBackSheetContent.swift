import SwiftUI

struct WelcomeBackSheetContent: View {
    let onResume: () -> Void
    let onStartOver: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Capsule()
                 .fill(Color(red: 0.84, green: 0.84, blue: 0.84))
                 .frame(width: 84, height: 4)  // fully customizable
                 .padding(.top, 10)

            // Header
            VStack(spacing: 8) {
                Text("Welcome back 👋")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(Color(red: 0.04, green: 0.04, blue: 0.04))

                Text(
                    "You left \"Meeting Room Roleplay\" partway through. Want to pick up where you were or start fresh?"
                )
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(Color(red: 0.29, green: 0.33, blue: 0.40))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            // Buttons
            VStack(spacing: 10) {
                MainButton(action: onResume) {
                    Text("Resume my conversation")
                        .foregroundStyle(.white)
                        .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .title2))
                        .frame(maxWidth: .infinity)
                }

                OutlinedButton(title: "Start over", action: onStartOver)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

#Preview {
    ZStack {
        Color.white.ignoresSafeArea()
        VStack {
            Spacer()
            WelcomeBackSheetContent(
                onResume: { print("resume") },
                onStartOver: { print("start over") }
            )
        }
    }
}
