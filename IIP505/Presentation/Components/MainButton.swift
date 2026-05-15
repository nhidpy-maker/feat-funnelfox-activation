import SwiftUI

struct MainButton<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: Content
    let width: CGFloat?
    let height: CGFloat?
    let padding: EdgeInsets

    init(
        action: @escaping () -> Void,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        padding: EdgeInsets = .init(top: 16, leading: 40, bottom: 16, trailing: 40),
        @ViewBuilder content: () -> Content
    ) {
        self.action = action
        self.width = width
        self.height = height
        self.padding = padding
        self.content = content()
    }

    init(
        title: String,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        padding: EdgeInsets = .init(top: 16, leading: 40, bottom: 16, trailing: 40),
        action: @escaping () -> Void
    ) where Content == Text {
        self.action = action
        self.width = width
        self.height = height
        self.padding = padding
        self.content = Text(title)
    }

    var body: some View {
        Button(action: action) {
            content
                .padding(padding)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(
                            Color(hex: "3EA5EF")
                                .shadow(.inner(color: .white.opacity(0.5), radius: 12, x: -12, y: -8))
                                .shadow(.inner(color: Color(hex: "1A90E5").opacity(0.6), radius: 5, x: 3, y: 6))
                                .shadow(.inner(color: Color(hex: "F4FEFE").opacity(0.4), radius: 1, x: -2, y: -2))
                        )
                )
        }
        .buttonStyle(.plain)
        .shadow(
            color: Color(hex: "0094FF").opacity(0.4),
            radius: 3,
            x: 0,
            y: 2
        )
    }
}

#Preview {
    VStack(spacing: 16) {
        MainButton(title: "Continue") {
            print("Tapped title")
        }

        MainButton(action: { print("Tapped icon") }) {
            Image("ic_rocket")
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
        }

        MainButton(action: { print("Tapped combo") }) {
            HStack(spacing: 8) {
                Image("ic_rocket")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                Text("Launch")
            }
        }
    }
    .padding(16)
}
