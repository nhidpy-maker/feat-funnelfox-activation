import SwiftUI

struct ActivationView: View {
    @State var viewModel: ActivationViewModel

    init(viewModel: ActivationViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack(alignment: .top) {
            decorativeBackground

            if viewModel.isLoading {
                loadingView
                    .transition(.opacity)
            } else {
                contentStack
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.3), value: viewModel.isLoading)
        .animation(.easeInOut(duration: 0.25), value: viewModel.errorMessage)
    }

    // MARK: - Background

    private var decorativeBackground: some View {
        ZStack {
            Color(hex: "#f1f5fd")

            Ellipse()
                .fill(Color(hex: "#98d3fd"))
                .frame(width: 569, height: 569)
                .offset(x: -80, y: -260)

            Ellipse()
                .fill(Color(hex: "#41a7f0"))
                .frame(width: 585, height: 585)
                .offset(x: 90, y: -240)

            Color(hex: "#f1f5fd").opacity(0.6)
        }
        .ignoresSafeArea()
    }

    // MARK: - Main content

    private var contentStack: some View {
        VStack(spacing: 0) {
            topBar

            if let message = viewModel.errorMessage {
                errorBanner(message: message)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            Text("Enter your\nemail address to active\nyour subscription")
                .font(.custom("BricolageGrotesque-Bold", size: 28))
                .foregroundStyle(Color.black)
                .multilineTextAlignment(.center)
                .tracking(-0.4)
                .padding(.horizontal, 40)
                .padding(.top, viewModel.errorMessage != nil ? 16 : 52)

            inputField
                .padding(.top, 32)

            Text("Make sure you use the email address you registered with.")
                .font(.custom("BricolageGrotesque-Medium", size: 16))
                .foregroundStyle(Color(hex: "#767676"))
                .multilineTextAlignment(.center)
                .tracking(-0.4)
                .lineSpacing(6)
                .padding(.horizontal, 40)
                .padding(.top, 12)

            Spacer()

            activateButton
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            Spacer()
            if viewModel.onSkip != nil {
                Button {
                    viewModel.onSkip?()
                } label: {
                    Text("Skip")
                        .font(.custom("BricolageGrotesque-Medium", size: 16))
                        .foregroundStyle(Color(hex: "#272727"))
                        .tracking(-0.4)
                }
                .padding(.trailing, 24)
            }
        }
        .frame(height: 53)
        .padding(.top, 44)
    }

    // MARK: - Input field

    private var inputField: some View {
        ZStack {
            if viewModel.emailInput.isEmpty {
                Text("Your email address")
                    .font(.custom("BricolageGrotesque-Medium", size: 28))
                    .foregroundStyle(Color(hex: "#939393"))
                    .tracking(-0.4)
                    .allowsHitTesting(false)
            }
            TextField("", text: $viewModel.emailInput)
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .font(.custom("BricolageGrotesque-SemiBold", size: 28))
                .foregroundStyle(Color(hex: "#272727"))
                .tracking(-0.4)
                .multilineTextAlignment(.center)
                .tint(Color(hex: "#3ea5ef"))
                .frame(height: 37)
        }
        .padding(.horizontal, 37)
    }

    // MARK: - Activate button

    private var activateButton: some View {
        let isEmpty = viewModel.emailInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return Button {
            Task { await viewModel.activate() }
        } label: {
            Text("Activate")
                .font(.custom("BricolageGrotesque-SemiBold", size: 16))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
        }
        .background(Color(hex: "#3ea5ef"))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 24)
        .padding(.bottom, 40)
        .disabled(isEmpty)
        .opacity(isEmpty ? 0.5 : 1)
    }

    // MARK: - Error banner

    private func errorBanner(message: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 14)
                .foregroundStyle(Color(hex: "#f5f5f5"))
            Text(message)
                .font(.custom("BricolageGrotesque-SemiBold", size: 14))
                .foregroundStyle(Color(hex: "#f5f5f5"))
                .tracking(-0.4)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .frame(height: 40)
        .background(Color(hex: "#cf9d26"))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color(hex: "#fbd375"), lineWidth: 1))
    }

    // MARK: - Loading view

    private var loadingView: some View {
        ZStack {
            decorativeBackground

            VStack {
                Spacer()
                loadingCard
                    .padding(.horizontal, 24)
                Spacer()
            }
        }
    }

    private var loadingCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            loadingRow("Analyzing your goals and interests", active: true)
            loadingRow("Building personalized scenarios...", active: true)
            loadingRow("Evaluating your current level", active: true)
            HStack {
                Spacer()
                loadingRow("Finalizing your daily schedule...", active: false)
            }
            HStack {
                Spacer()
                loadingRow("One moment please...", active: false)
            }
            HStack {
                Spacer()
                loadingRow("Designing your personal learning path...", active: false)
            }
        }
        .padding(24)
        .frame(width: 347)
        .background(Color(hex: "#034549").opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(hex: "#82f1f8"), lineWidth: 1)
        )
    }

    private func loadingRow(_ text: String, active: Bool) -> some View {
        Text(text)
            .font(.custom("BricolageGrotesque-Medium", size: 15.5))
            .foregroundStyle(Color(hex: active ? "#76c3fa" : "#cce0ee"))
            .tracking(-0.44)
    }
}
