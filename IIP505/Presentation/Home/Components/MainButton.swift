import SwiftUI

struct MainButton<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: Content

    init(action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.action = action
        self.content = content()
    }

    init(title: String, action: @escaping () -> Void) where Content == Text {
        self.action = action
        self.content = Text(title)
    }

    var body: some View {
        Button(action: action) {
            content
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(Color(red: 0.24, green: 0.65, blue: 0.94))
                .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .shadow(
            color: Color(red: 0.20, green: 0.67, blue: 1.0).opacity(0.3),
            radius: 12,
            x: 0,
            y: 8
        )
    }
}

#Preview {
    VStack(spacing: 16) {
        MainButton(title: "Resume my conversation") {
            print("Tapped")
        }

        MainButton(action: { print("Tapped") }) {
            HStack(spacing: 8) {
                Text("Got it — let's go")
                Image("ic_rocket")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
            }
        }
    }
    .padding(16)
}
