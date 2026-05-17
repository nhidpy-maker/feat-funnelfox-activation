import SwiftUI

struct DynamicHeightSheetModifier<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let title: String?
    let subtitle: String?
    let showsDragHandle: Bool
    let sheetContent: SheetContent
    @State private var sheetContentHeight: CGFloat = 0

    init(
        isPresented: Binding<Bool>,
        title: String?,
        subtitle: String?,
        showsDragHandle: Bool,
        sheetContent: @escaping () -> SheetContent
    ) {
        _isPresented = isPresented
        self.title = title
        self.subtitle = subtitle
        self.showsDragHandle = showsDragHandle
        self.sheetContent = sheetContent()
    }

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                ScrollView {
                    VStack(spacing: 12) {
                        if showsDragHandle {
                            dragHandle
                        }

                        if title != nil || subtitle != nil {
                            header
                        }

                        sheetContent
                    }
                    .frame(maxWidth: .infinity)
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .onAppear {
                                    var transaction = Transaction()
                                    transaction.disablesAnimations = true
                                    withTransaction(transaction) {
                                        sheetContentHeight = proxy.size.height
                                    }
                                }
                                .onChange(of: proxy.size.height) { _, newHeight in
                                    updateSheetHeight(newHeight)
                                }
                        }
                    )
                }
                .scrollDisabled(true)
                .presentationDetents([.height(sheetContentHeight)])
            }
    }

    private var dragHandle: some View {
        Capsule()
            .fill(Color(red: 0.84, green: 0.84, blue: 0.84))
            .frame(width: 84, height: 4)
            .padding(.top, 10)
    }

    private var header: some View {
        VStack(spacing: 8) {
            if let title {
                Text(title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(Color(red: 0.04, green: 0.04, blue: 0.04))
            }
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(Color(red: 0.29, green: 0.33, blue: 0.40))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func updateSheetHeight(_ newHeight: CGFloat) {
        if sheetContentHeight != newHeight {
            sheetContentHeight = newHeight
        }
    }
}

extension View {
    public func dynamicHeightSheet<SheetContent: View>(
        isPresented: Binding<Bool>,
        title: String? = nil,
        subtitle: String? = nil,
        showsDragHandle: Bool = true,
        @ViewBuilder content: @escaping () -> SheetContent
    ) -> some View {
        modifier(
            DynamicHeightSheetModifier(
                isPresented: isPresented,
                title: title,
                subtitle: subtitle,
                showsDragHandle: showsDragHandle,
                sheetContent: content
            )
        )
    }
}

#Preview("Dynamic Height Sheet") {
    PreviewWrapper()
}

struct PreviewWrapper: View {
    @State private var showSheet = true

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.blue.opacity(0.15),
                    Color.white
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Button("Show Sheet") {
                showSheet = true
            }
            .font(.headline)
        }
        .dynamicHeightSheet(
            isPresented: $showSheet,
            title: "Report Scenario",
            subtitle:
                "Review the details below before continuing with your report submission.",
            showsDragHandle: true
        ) {
            VStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.blue.opacity(0.15))
                    .frame(height: 120)
                    .overlay {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 42))
                            .foregroundStyle(.blue)
                    }

                VStack(spacing: 8) {
                    Text("Scenario Details")
                        .font(.headline)

                    Text(
                        "This dynamic sheet automatically adjusts its height based on the content size."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }

                Button {
                } label: {
                    Text("Continue")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(16)
        }
    }
}
