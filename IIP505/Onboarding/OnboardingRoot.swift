// EnglishTutor/Onboarding/OnboardingRoot.swift
import SwiftUI
import FactoryKit

struct BootstrapOutcome {
    let flow: FlowSpec
    let assignment: FlowAssignment
}

struct OnboardingRootCoordinator {
    let store: OnboardingConfigStore
    let anonIds: AnonIdProvider
    let bucketer: FlowBucketer
    let analytics: OnboardingAnalytics

    func bootstrap() async throws -> BootstrapOutcome {
        let cfg = try await store.load()
        let assignment = bucketer.assign(config: cfg, anonId: anonIds.anonId)
        analytics.flowAssigned(flowId: assignment.flowId, isSticky: assignment.isSticky)
        let flow = cfg.flows.first(where: { $0.flowId == assignment.flowId })?.spec
                ?? cfg.flows.first(where: { $0.flowId == cfg.fallbackFlowId })?.spec
                ?? cfg.flows.first!.spec
        return BootstrapOutcome(flow: flow, assignment: assignment)
    }
}

struct OnboardingRoot: View {
    @Bindable var legacyProfile: UserProfile

    @State private var engine: OnboardingEngine?
    @State private var finalizeVM: OnboardingFinalizeViewModel?
    @State private var loadError: String?
    @State private var bootstrapOutcome: BootstrapOutcome?
    @State private var finalizeContent: FinalizeFlowConfig?
    @State private var sharedProfile = OnboardingUserProfile()
    @State private var sharedAnalytics = OnboardingAnalytics()
    @Environment(AppCoordinator.self) private var appCoordinator
    #if DEBUG
    @State private var showDebugEndScreen = false
    #endif

    @Injected(\.networkMonitor) private var networkMonitor

    private let coordinator = OnboardingRootCoordinator(
        store: RemoteConfigStore(fallback: BundledConfigStore()),
        anonIds: AnonIdProvider(),
        bucketer: FlowBucketer(),
        analytics: OnboardingAnalytics()
    )

    var body: some View {
        ZStack {
            if let finalizeVM {
                OnboardingFinalizeView(viewModel: finalizeVM)
            } else if let engine {
                OnboardingEngineView(engine: engine)
            } else if let loadError {
                VStack {
                    Text("Couldn't load onboarding")
                        .font(AppTheme.Font.display(17, .semibold))
                    Text(loadError)
                        .font(AppTheme.Font.body(13))
                        .foregroundStyle(.secondary)
                }
            } else {
                ProgressView()
            }

            #if DEBUG
            if showDebugEndScreen {
                DebugOnboardingEndScreen(
                    onRestart: restartOnboarding,
                    onContinue: { legacyProfile.onboarded = true }
                )
                .transition(.opacity)
            }
            #endif
        }
        #if DEBUG
        .animation(.easeInOut(duration: 0.25), value: showDebugEndScreen)
        #endif
        .task { await bootstrap() }
    }

    private func bootstrap() async {
        // Load both Block A and Block B configs in parallel — Block B is
        // small and shippable from the bundle, so even a flaky network
        // doesn't block onboarding from starting.
        async let blockA = coordinator.bootstrap()
        async let blockB: FinalizeFlowConfig? = try? Container.shared.finalizeConfigStore().load()
        do {
            let outcome = try await blockA
            let content = await blockB
            await MainActor.run {
                self.bootstrapOutcome = outcome
                self.finalizeContent = content
                self.engine = makeEngine(from: outcome)
            }
        } catch {
            await MainActor.run { self.loadError = "\(error)" }
        }
    }

    private func makeEngine(from outcome: BootstrapOutcome) -> OnboardingEngine {
        OnboardingEngine(
            flow: outcome.flow,
            profile: sharedProfile,
            analytics: sharedAnalytics,
            onCompleted: { startFinalize() }
        )
    }

    private func startFinalize() {
        guard let content = finalizeContent else {
            // Block B config unavailable — fall through to legacy completion
            // so the user isn't stuck after Block A finishes.
            finishOnboarding()
            return
        }
        finalizeVM = OnboardingFinalizeViewModel(
            content: content,
            profile: sharedProfile,
            submitUseCase: Container.shared.submitOnboardingUseCase(),
            analytics: sharedAnalytics,
            tracker: HardDropTracker(),
            networkMonitor: networkMonitor,
            onDone: { _ in finishOnboarding() }
        )
    }

    private func finishOnboarding() {
        #if DEBUG
        showDebugEndScreen = true
        #else
        legacyProfile.onboarded = true
        #endif
    }

    #if DEBUG
    private func restartOnboarding() {
        UserDefaults.standard.removeObject(forKey: "onboarding.profile.answers.v1")
        UserDefaults.standard.removeObject(forKey: "onboarding.resume.v1")
        showDebugEndScreen = false
        engine = nil
        finalizeVM = nil
        sharedProfile = OnboardingUserProfile()
        if let outcome = bootstrapOutcome {
            engine = makeEngine(from: outcome)
        } else {
            Task { await bootstrap() }
        }
    }
    #endif
}

#if DEBUG
private struct DebugOnboardingEndScreen: View {
    let onRestart: () -> Void
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            AppTheme.Color.appBg.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                Text("Onboarding complete")
                    .font(AppTheme.Font.display(28, .bold))
                    .multilineTextAlignment(.center)
                Text("DEBUG: choose what to do next")
                    .font(AppTheme.Font.body(14))
                    .foregroundStyle(.secondary)
                Spacer()
                VStack(spacing: 12) {
                    Button(action: onRestart) {
                        Text("Restart onboarding")
                            .font(AppTheme.Font.body(17, .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(AppTheme.Color.brandBlueActive, in: Capsule())
                    }
                    Button(action: onContinue) {
                        Text("Continue to app")
                            .font(AppTheme.Font.body(17, .semibold))
                            .foregroundStyle(AppTheme.Color.brandBlueActive)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(
                                Capsule().stroke(AppTheme.Color.brandBlueActive, lineWidth: 1.5)
                            )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
    }
}
#endif
