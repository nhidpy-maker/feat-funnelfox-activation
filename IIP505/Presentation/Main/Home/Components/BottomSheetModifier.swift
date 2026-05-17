import SwiftUI

extension View {
   @ViewBuilder
    func ios26BottomSheet(fraction: CGFloat) -> some View {
        if #available(iOS 26.0, *) {
            self
                .presentationDetents([.fraction(fraction)])
        } else {
            self
                .presentationDetents([.fraction(fraction - 0.02)])
                .presentationCornerRadius(33.5)
        }
    }
}

#Preview("iOS26 Bottom Sheet") {
    IOS26BottomSheetPreview()
}

struct IOS26BottomSheetPreview: View {
    @State private var showSheet = true

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.purple.opacity(0.2),
                    Color.white
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Button("Show Bottom Sheet") {
                showSheet = true
            }
            .font(.headline)
        }
        .sheet(isPresented: $showSheet) {
            VStack(spacing: 20) {
                Capsule()
                    .fill(Color.gray.opacity(0.4))
                    .frame(width: 70, height: 5)
                    .padding(.top, 8)

                Image(systemName: "sparkles.rectangle.stack")
                    .font(.system(size: 48))
                    .foregroundStyle(.purple)

                VStack(spacing: 8) {
                    Text("Custom Bottom Sheet")
                        .font(.title3)
                        .fontWeight(.bold)

                    Text(
                        "This preview demonstrates the ios26BottomSheet modifier with adaptive presentation detents."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                }

                Button("Continue") {

                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.purple)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Spacer(minLength: 0)
            }
            .padding()
            .ios26BottomSheet(fraction: 0.42)
        }
    }
}

