import SwiftUI

struct ScenarioDetailView: View {
    @State private var viewModel: ScenarioDetailViewModel
    @Environment(\.dismiss) private var dismiss
    private let onStartConversation: () -> Void

    init(
        viewModel: ScenarioDetailViewModel,
        onStartConversation: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onStartConversation = onStartConversation
    }

    var body: some View {
        ZStack {
            Image("bg_quiz")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

            GeometryReader { proxy in
                Image("img_robot")
                    .resizable()
                    .scaledToFit()
                    .frame(width: proxy.size.width * 0.70)
                    .position(
                        x: proxy.size.width / 2,
                        y: proxy.size.height * 0.65
                    )
            }

            VStack(alignment: .leading, spacing: 24) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .ios26Button()

                Text("First Day at the Office")
                    .font(
                        AppFont.custom(
                            size: 28,
                            weight: .bold,
                            relativeTo: .largeTitle
                        )
                    )
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, alignment: .center)

                SituationSectionView(
                    text:
                        "You're starting a new job at a tech company in Singapore. It's 9am, Monday. You're standing by the coffee machine when your colleague — Jamie, a product manager — walks over and introduces themselves. You've never met before."
                )

                Spacer(minLength: 0)

                MainButton(
                    action: onStartConversation
                ) {
                    HStack(spacing: 8) {
                        Text("Continue")
                            .font(
                                AppFont.custom(
                                    size: 16,
                                    weight: .bold,
                                    relativeTo: .headline
                                )
                            )
                            .foregroundStyle(Color.white)

                        Image(systemName: "arrow.forward")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 40)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .topLeading
            )
        }
    }
}

struct Ios26Button: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .padding(12)
                .glassEffect(.clear.interactive())
        } else {
            content
        }

    }
}

extension View {
    func ios26Button() -> some View {
        self.modifier(Ios26Button())
    }
}

#Preview {
    ScenarioDetailView(viewModel: ScenarioDetailViewModel(id: ""))
}
