import SwiftUI

struct SpeakerButton: View {
    let action: () -> Void
    
    var body: some View {
        Button {
            action()
        } label: {
            Image("ic_speaker")
                .font(.system(size: 20))
                .foregroundStyle(Color(hex: "7AC7FF"))
                .frame(width: 36, height: 36)
                .background(
                    Circle().fill(.ultraThinMaterial)
                )
        }
        .buttonStyle(.plain)
    }
}
