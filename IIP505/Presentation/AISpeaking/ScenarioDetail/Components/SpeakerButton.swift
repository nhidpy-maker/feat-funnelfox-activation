import SwiftUI

struct SpeakerButton: View {
    let action: () -> Void
    
    var body: some View {
        Button {
            action()
        } label: {
            Image("ic_speaker")
                .font(.system(size: 20))
        }
        .frame(width: 36, height: 36)
        .background(.white)
        .clipShape(Circle())
    }
}
