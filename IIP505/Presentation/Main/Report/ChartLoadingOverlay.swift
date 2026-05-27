import SwiftUI

/// Translucent loading overlay shown on top of a report chart card while
/// its data holder is fetching fresh data for a new filter selection.
struct ChartLoadingOverlay: View {
    var cornerRadius: CGFloat = 16
    var tintColor: Color = Color(hex: "#3ea5ef")

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .opacity(0.7)
            ProgressView()
                .progressViewStyle(.circular)
                .tint(tintColor)
                .scaleEffect(1.1)
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    ZStack {
        Color(hex: "#f5f5f7").ignoresSafeArea()
        ChartLoadingOverlay()
            .frame(width: 320, height: 200)
    }
}
