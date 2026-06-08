import SwiftUI

struct ActivationView: View {
    @State var viewModel: ActivationViewModel

    init(viewModel: ActivationViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppColor.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Error banner
                if let errorMessage = viewModel.errorMessage {
                    errorBanner(message: errorMessage)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                // Mascot + content
                HStack(alignment: .bottom, spacing: 0) {
                    Image("Mascot")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 130)
                        .padding(.leading, 24)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Enter your email address to active your subscription")
                            .font(AppFont.title3)
                            .foregroundStyle(AppColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
                .padding(.bottom, 32)

                // Email field + hint + button
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Your email address", text: $viewModel.emailInput)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                            .font(AppFont.body)
                            .foregroundStyle(AppColor.textPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(AppColor.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(AppColor.border, lineWidth: 1)
                            )

                        Text("Make sure you use the email address you registered with")
                            .font(AppFont.caption1)
                            .foregroundStyle(AppColor.textSecondary)
                    }

                    Button {
                        Task { await viewModel.activate() }
                    } label: {
                        Group {
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Activate")
                                    .font(AppFont.headline)
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                    }
                    .background(AppColor.Brand.primary)
                    .clipShape(Capsule())
                    .disabled(viewModel.isLoading || viewModel.emailInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(viewModel.emailInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.errorMessage)
    }

    private func errorBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.white)
            Text(message)
                .font(AppFont.subheadline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(AppColor.error)
    }
}
