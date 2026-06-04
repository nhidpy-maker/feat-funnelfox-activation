import SwiftUI

struct OnboardingFinalizeView: View {
    @State var viewModel: OnboardingFinalizeViewModel

    init(viewModel: OnboardingFinalizeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            switch viewModel.state {
            case .summary:
                if let spec = viewModel.content.summarySpec {
                    SummaryRenderer(
                        spec: spec,
                        profile: viewModel.profile,
                        onAdvance: { viewModel.tapContinueOnSummary() }
                    )
                    .task(id: "summary") { viewModel.didAppear(state: .summary) }
                }

            case .submitting, .submitted, .failed:
                if let spec = viewModel.content.loadingSpec {
                    LoadingRenderer(
                        spec: spec,
                        phase4Complete: isSubmitted,
                        onAnimationFinished: { viewModel.onLoadingAnimationFinished() },
                        onRetry: isFailed ? { viewModel.tapRetry() } : nil
                    )
                    .id(viewModel.attemptId)
                    .task(id: loadingTaskId) { viewModel.didAppear(state: viewModel.state) }
                }

            case .completed(let path):
                LearningPathRenderer(
                    learningPath: path,
                    onAdvance: { viewModel.tapContinueOnLearningPath() }
                )
                .task(id: "completed") { viewModel.didAppear(state: viewModel.state) }
            }
        }
    }

    private var isSubmitted: Bool {
        if case .submitted = viewModel.state { return true }
        return false
    }

    private var isFailed: Bool {
        if case .failed = viewModel.state { return true }
        return false
    }

    /// Unique task id per loading-substate so analytics fires on each
    /// transition (submitting → submitted, etc.) without re-triggering on
    /// unrelated view updates.
    private var loadingTaskId: String {
        switch viewModel.state {
        case .submitting:  return "submitting-\(viewModel.attemptId)"
        case .submitted:   return "submitted-\(viewModel.attemptId)"
        case .failed:      return "failed-\(viewModel.attemptId)"
        default:           return "loading"
        }
    }
}
