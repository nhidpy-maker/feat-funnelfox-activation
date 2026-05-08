import SwiftUI

struct OutlinedButton<Content: View>: View {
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
                .foregroundStyle(Color(red: 0.24, green: 0.65, blue: 0.94))
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(Color(red: 0.93, green: 0.95, blue: 0.97))
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            Color(red: 0.24, green: 0.65, blue: 0.94),
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 16) {
        OutlinedButton(title: "Start over") {
            print("Tapped")
        }

        OutlinedButton(action: { print("Tapped") }) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.counterclockwise")
                Text("Reset progress")
            }
        }
    }
    .padding(16)
}
