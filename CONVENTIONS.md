# CONVENTIONS.md — how code is written in this app

Harvested from the existing iOS codebase (`IIP505`, product "Languoso"). These are the
concrete rules a new dev/agent must follow to match what's already there. Cite-by-example
paths are under `/private/tmp/languoso-app-src/IIP505/`. See `decisions/0003-tech-stack.md`
for the stack and `IIP505/CLAUDE.md` for the original author notes (note: that file's
"dummyjson / APIClient" networking section is **stale** — networking is SDK-mediated).

## Layer rules (Clean Architecture — enforced by the `ios-code-reviewer` subagent)
- **One-way dependency: Presentation → Domain ← Data**, wired by `App/DI`. Never cross it.
- **Presentation must not import or reference `Data/`.** ViewModels go through **UseCases only** — never call a Repository or DataSource directly. (e.g. `Presentation/Main/Home/HomeViewModel.swift` injects `GetLessonsUseCase`, not `LessonRepository`.)
  - ViewModels should avoid `import SwiftUI` where practical. Some (e.g. `HomeViewModel`) still import it for `Color` on UI-metadata structs — a known soft spot, not a pattern to extend.
- **Domain is pure Swift**: `Entities/` are `Sendable` structs/enums; `Repositories/` are protocols only; `UseCases/` conform to `UseCase` (`Input: Sendable`, `Output: Sendable`). No imports of Data or Presentation. (e.g. `Domain/UseCases/UseCase.swift`, `Domain/Repositories/LessonRepository.swift`)
- **Data depends on Domain** (implements its Repository protocols), never on Presentation. Every DTO→entity conversion lives in a **Mapper** with a `toDomain()` method. (e.g. `Data/Repositories/LessonRepositoryImpl.swift` + `Data/Mappers/LessonMapper.swift`)

## File / folder layout
```
App/                  IIP505App.swift (entry), DI/ (FactoryKit modules), SDK/SDKContainer.swift
Presentation/         DesignSystem/, Common/, Components/, Splash/, Paywall/, Main/<Feature>/
Domain/               Entities/, Repositories/ (protocols), UseCases/
Data/                 Repositories/, Mappers/, Services/, TokenStorage.swift
Core/                 Audio/, Speech/, MascotModel/, Network/, Utils/
Onboarding/           self-contained onboarding engine (config-driven), Finalize/, Renderers/
Tracking/             AdjustManager, DeeplinkHandler, AppSecrets
Resources/Fonts/      Bricolage Grotesque .ttf (auto-bundled via PBXFileSystemSynchronizedRootGroup)
```
- A feature under `Presentation/Main/<Feature>/` owns: `<Feature>View.swift`, `<Feature>ViewModel.swift`, `<Feature>Route.swift`, `<Feature>CoordinatorView.swift`, `Components/`.
- Drop a `.ttf` into `Resources/Fonts/` and it is bundled automatically (folder is a synchronized root group). Register new weights in `AppFont.Weight`.

## Naming
- ViewModels: `XxxViewModel`, **`final class`**, `@MainActor @Observable`, conform to `BaseViewModel` (a `@MainActor protocol … : AnyObject` marker). Expose mutating state as `private(set)`. (e.g. `ReportViewModel.swift`)
- Views: `XxxView: View`, hold the VM as **`@State private var viewModel`** (NOT `@StateObject`), init with `_viewModel = State(initialValue:)`. Handle all four `ViewState` cases.
- Repositories: protocol `XxxRepository` (Domain) + `XxxRepositoryImpl` (Data). UseCases: `VerbNounUseCase` (e.g. `GetDashboardUseCase`, `SubmitOnboardingUseCase`).
- Mappers: `XxxMapper` with static `toDomain(_:)` (and `toSDKRequest`/`toDTO` for the outbound direction).
- Domain entities crossing actor/SDK boundaries: `nonisolated struct … : Sendable`.

## Dependency injection (FactoryKit)
- Register in the **DI module that matches the dependency's layer**, don't create new containers: `ServiceModule` (SDK client, token store — `.singleton`), `RepositoryModule`, `UseCaseModule`, `NavigationModule` (`AppCoordinator` + per-tab `Router` as `.shared` so nav survives tab switches), `ViewModelModule` (transient, `@MainActor`), `UtilModule` (platform/speech selection).
- Resolve from a View with `@Injected(\.foo)` or `Container.shared.foo()`. ViewModels needing runtime args use a **`ParameterFactory`** (e.g. `scenarioDetailViewModel(id)`, `quizViewModel(introAudio)`).
- There is **no** `AppDIContainer`/`SceneDIContainer` (removed when FactoryKit landed; the empty `AISpeakingSceneDIContainer.swift` is a leftover — don't revive it).

## Networking (SDK-mediated — never hand-roll URLs)
- All HTTP goes through **`AperoServiceKitSwift`** `ApeClient` (`sdk.auth.*`, `sdk.learning.*`, `sdk.explore.*`, `sdk.upload.*`), resolved as a `.singleton` from `ServiceModule`. Repositories call it and map results. (e.g. `Data/Repositories/SpeakingSessionRepositoryImpl.swift`)
- Base URL + token-refresh closure live in `App/SDK/SDKContainer.swift`. The full HTTP contract is `contracts/api/openapi.yaml` (harvested from `IIP505/doc/MOBILE_API_INTEGRATION.md`) — **obey it, don't guess hosts**.
- The streaming session endpoint is **SSE**; map events through `SpeakingSessionMapper`. Audio turns upload via `sdk.upload.uploadFile(...)` (presigned S3 PUT), best-effort with exponential-backoff retry, falling back to text-only.

## Navigation
- **App-level**: `AppCoordinator` holds a global `Stage` (`splash → onboarding → main`) and global modals; `AppCoordinatorView` is the root. The **paywall is presented globally** here via `paywallGate.presentedPlacement` (a `fullScreenCover`).
- **Feature-level**: each tab owns a `Router<R: Routable>` (`path`/`sheet`/`cover`); `RouterView` embeds the `NavigationStack(path:)`; each `<Feature>CoordinatorView` maps `<Feature>Route` cases to destinations (resolving the destination VM inline via `Container.shared`). Route enums conform to `Routable` (`Hashable & Identifiable where ID == Self`).
- There are **3 tabs**: Home, Explore, Report. Settings & Language are **not tabs** — they live inside the Report tab's stack. The AI-speaking flow (ScenarioDetail → Speaking → Quiz → Summary) is pushed within the originating tab's stack; step ordering lives in `HomeCoordinatorView`/`ExploreCoordinatorView` (there is no separate `AISpeakingFlow.swift`).
- The tab bar auto-hides when the active router's `path` is non-empty (pushed screens go fullscreen).

## Runtime / platform branching
- Gate iOS-26-only chrome and APIs with `if #available(iOS 26.0, *)`: native `TabView` + Liquid Glass / `.glassEffect` vs the legacy `PillTabBar` (`LegacyTabBarHost`); `SpeechAnalyzer` (26+) vs `SFSpeechRecognizer` (older), selected in `UtilModule`. Follow the existing branch, don't add new unconditional 26-only calls.

## Design values (no hardcoding — pull from the design system)
- Colors via `AppColor.*` (semantic + `AppColor.Brand` ramp from the asset catalog; component palettes like `AppColor.Quiz`, `AppColor.Summary`). One-off hex via `Color(hex:)` (`Core/Utils/Color+Hex.swift`) only when unavoidable.
- Fonts via `AppFont.*` (Bricolage Grotesque; `AppFont.title3`, `AppFont.body`, …) — they scale with Dynamic Type.
- Spacing/radii/shadows are currently **inline literals with a de-facto scale** (spacing 4/8/12/16/20/24; radius 8/12/16/20/24; drop shadow `black @ 0.05, y:4, radius 8–16`). There is no central constants file — see `contracts/design/tokens.json` for the captured scale; prefer those values over new magic numbers.
- Bottom sheets: use the shared `.baseBottomSheet(...)` modifier (`Presentation/Components/BaseBottomSheetModifier.swift`), not raw `.sheet { }`.
- Assets referenced by name (`Image("ic_home")`); check `Assets.xcassets` before adding.

## Async / state patterns
- `ViewState<T>` for load screens; **pagination** VMs expose `private(set) var isLoadingMore`/`hasMore`, guard `loadMore()` with `hasMore && !isLoadingMore`, and on a load-more error keep the existing `.loaded` state.
- Retry network-fragile operations with **exponential backoff** (scoring: 1+2 retries 2s/4s; audio upload: 3 retries 1s/2s/4s). Never show a zero/empty result where a retry could recover (e.g. Summary never renders a 0-score; it stays on the retry screen).
- Prefer `AppLogger` (`Core/Utils/AppLogger.swift`, categories `network`/`app`/`ui`) over `print`. (Note: paywall/onboarding code still has stray `print("[Paywall] …")` debug lines — don't copy that.)

## Localization / copy
- Some inline comments, TODOs, and user-facing loading/error strings are in **Vietnamese** — preserve the original language when editing nearby code (e.g. "Thử lại đánh giá", "Đang kết nối...").

## Testing
- **No test target exists yet** (`xcodebuild test` fails). Day-to-day is `Cmd+R`/`Cmd+B` in Xcode. Feature acceptance criteria in `features/<name>/spec.md` are the intended gate but are **not yet machine-enforced** — verify manually until a test target is added.

## Known placeholders / soft spots (don't mistake for real, don't extend)
- Hardcoded UI placeholders: `HomeViewModel.streak = 2`, `HomeViewModel.isPro = true`, `SettingViewModel.isPro = false`, default language id `"US"`, Setting "You're using Pro Plan" copy. Charts fall back to `.preview` mock data on empty API responses.
- `RevenueCatManager.isPremium` has commented test-toggle lines — make sure the real entitlement check is the one compiled in.
- Re-target is implemented by **re-calling the onboarding endpoint**, not a dedicated retarget API.
- Dead/unused: several `Home/Components/*SheetContent.swift`, `LearningPathAnimationDemo.swift`, `STTServiceStub`/`TTSServiceStub`, `SpeakingScore` (superseded by `SessionScore`), `AISpeakingSceneDIContainer.swift`.
