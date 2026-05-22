//
//  BaseBottomSheetModifier.swift
//  IIP505
//
//  Created by Đoàn Quang on 17/5/26.
//

import SwiftUI


extension View {
   @ViewBuilder
    func IOS26BottomSheet() -> some View {
        if #available(iOS 26.0, *) {
            self
        } else {
            self
                .presentationCornerRadius(33.5)
                .presentationBackground(Color(hex: "EDF2F8"))
        }
    }
}

struct BottomSheetButton {
    let title: String
    var icon: String? = nil
    let role: ButtonRole?
    let action: () -> Void
}

struct BottomSheetFunctionButtons {
    var primary: BottomSheetButton?
    var secondary: BottomSheetButton?
}

@resultBuilder
struct BottomSheetButtonsBuilder {
    static func buildBlock(_ components: BottomSheetButton?...)
        -> BottomSheetFunctionButtons
    {
        var result = BottomSheetFunctionButtons()

        var seen = 0
        for btn in components where btn != nil {
            if seen == 0 {
                result.primary = btn
            } else if seen == 1 {
                result.secondary = btn
            }
            seen += 1
        }
        return result
    }
}

struct BaseBottomSheetModifier<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let fraction: CGFloat?
    let title: String?
    let subtitle: String?
    let showDragHandler: Bool
    let interactiveDismissDisabled: Bool
    let buttons: BottomSheetFunctionButtons?
    let sheetContent: SheetContent

    @State private var measuredHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            ScrollView {
                VStack(spacing: 12) {
                    if showDragHandler { dragHandler }

                    if title != nil || subtitle != nil { header }

                    sheetContent

                    if let buttons { buttonColumn(buttons) }
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 10)
                .padding(.horizontal, 15)
                .background(
                    GeometryReader { proxy in
                        Color.clear
                            .onAppear {
                                var tx = Transaction()
                                tx.disablesAnimations = true
                                withTransaction(tx) {
                                    measuredHeight = proxy.size.height
                                }
                            }
                            .onChange(of: proxy.size.height) { _, newHeight in
                                if measuredHeight != newHeight {
                                    measuredHeight = newHeight
                                }
                            }
                    }
                )
            }
            .scrollDisabled(true)
            .presentationDetents(
                fraction != nil
                    ? [.fraction(fraction!)] : [.height(measuredHeight)]
            )
            .presentationDragIndicator(.hidden)
            .IOS26BottomSheet()
            .interactiveDismissDisabled(interactiveDismissDisabled)
        }

    }

    private var dragHandler: some View {
        Capsule()
            .fill(Color(hex: "D5D5D5"))
            .frame(width: 85, height: 5)
            .padding(.top, 10)
    }

    private var header: some View {
        VStack(spacing: 10) {
            if let title = title {
                Text(title)
                    .font(.title3)
                    .bold()
            }
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }.padding(.horizontal, 15)
    }

    private func buttonColumn(_ buttons: BottomSheetFunctionButtons)
        -> some View
    {
        VStack {
            if let primary = buttons.primary {
                makeButton(primary, isPrimary: true)
            }
            if let secondary = buttons.secondary {
                makeButton(secondary, isPrimary: false)
            }
        }
    }

    @ViewBuilder
    private func makeButton(_ button: BottomSheetButton, isPrimary: Bool)
        -> some View
    {
        if isPrimary {
            ShadowedButton(
                background: Color(hex: "3EA5EF"),
                cornerRadius: 14,
                onClick: button.action
            ) {
                buttonLabel(button)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
        } else {
            Button(action: button.action) {
                buttonLabel(button)
                    .foregroundStyle(Color(hex: "3EA5EF"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color(hex: "3EA5EF"), lineWidth: 1.5)
                    )
            }
        }
    }

    @ViewBuilder
    private func buttonLabel(_ button: BottomSheetButton) -> some View {
        if let iconName = button.icon, !iconName.isEmpty {
            HStack(spacing: 8) {
                Image(systemName: iconName)
                    .font(.system(size: 16, weight: .semibold))
                Text(button.title)
                    .fontWeight(.semibold)
            }
        } else {
            Text(button.title)
                .fontWeight(.semibold)
        }
    }
}

extension View {
    func baseBottomSheet<SheetContent: View>(
        isPresented: Binding<Bool>,
        fraction: CGFloat? = nil,
        title: String? = nil,
        subtitle: String? = nil,
        showDragHandler: Bool = true,
        interactiveDismissDisabled: Bool = false,
        buttons: BottomSheetFunctionButtons? = nil,
        @ViewBuilder content: @escaping () -> SheetContent
    ) -> some View {
        modifier(
            BaseBottomSheetModifier(
                isPresented: isPresented,
                fraction: fraction,
                title: title,
                subtitle: subtitle,
                showDragHandler: showDragHandler,
                interactiveDismissDisabled: interactiveDismissDisabled,
                buttons: buttons,
                sheetContent: content()
            )
        )
    }
}

#Preview("Welcome Back") {
    struct WelcomeBackPreview: View {
        @State private var isPresented = true

        var body: some View {
            ZStack {
                Color(hex: "EEF3FB").ignoresSafeArea()
                Button("Show sheet") { isPresented = true }
                    .font(.headline)
            }
            .baseBottomSheet(
                isPresented: $isPresented,
                fraction: 0.38,
                showDragHandler: false
            ) {
                WelcomeBackSheetContent(
                    onResume: { isPresented = false },
                    onStartOver: { isPresented = false }
                )
            }
        }
    }
    return WelcomeBackPreview()
}

#Preview("Adaptive Learning Path (dynamic height)") {
    struct AdaptivePathPreview: View {
        @State private var isPresented = true

        var body: some View {
            ZStack {
                Color(red: 0.93, green: 0.95, blue: 0.97).ignoresSafeArea()
                Button("Show sheet") { isPresented = true }
                    .font(.headline)
            }
            .baseBottomSheet(
                isPresented: $isPresented,
                title: "Adaptive Learning Path",
                subtitle:
                    "Your lessons aren't fixed. They change based on how you actually speak"
            ) {
                AdaptiveLearningPathSheetContent()
            }
        }
    }
    return AdaptivePathPreview()
}

#Preview("Content Only (dynamic height)") {
    struct ContentOnlyPreview: View {
        @State private var isPresented = true

        var body: some View {
            ZStack {
                Color.white.ignoresSafeArea()
                Button("Show sheet") { isPresented = true }
                    .font(.headline)
            }
            .baseBottomSheet(isPresented: $isPresented) {
                VStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.blue.opacity(0.1))
                        .frame(height: 120)
                        .overlay {
                            Image(systemName: "doc.text.magnifyingglass")
                                .font(.system(size: 42))
                                .foregroundStyle(.blue)
                        }
                    Text("This is a bare content-only sheet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(16)
            }
        }
    }
    return ContentOnlyPreview()
}

#Preview("With Buttons (primary + secondary)") {
    struct WithButtonsPreview: View {
        @State private var isPresented = true

        var body: some View {
            ZStack {
                Color(hex: "EEF3FB").ignoresSafeArea()
                Button("Show sheet") { isPresented = true }
                    .font(.headline)
            }
            .baseBottomSheet(
                isPresented: $isPresented,
                title: "Start a New Session?",
                subtitle: "Your previous progress will be saved.",
                buttons: BottomSheetFunctionButtons(
                    primary: BottomSheetButton(
                        title: "Let's go",
                        icon: "play.fill",
                        role: nil,
                        action: { isPresented = false }
                    ),
                    secondary: BottomSheetButton(
                        title: "Maybe later",
                        role: .cancel,
                        action: { isPresented = false }
                    )
                )
            ) {
                Text("Are you ready to begin your next AI speaking session?")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
        }
    }
    return WithButtonsPreview()
}
