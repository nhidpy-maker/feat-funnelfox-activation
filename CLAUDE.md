# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

iOS app `IIP505` — SwiftUI + Swift Concurrency, deployment target **iOS 17.6 / 18.0**, Swift 5.0. Uses `dummyjson.com` as a sample backend (only the `Product` / `Topic` features actually call it). The active product features (Home, Explore, Report, AISpeaking) currently work off in-memory mock data.

The app branches its UI between iOS 18–25 and iOS 26+ at runtime (see `MainTabView` — custom `PillTabBar` on the older path, native `TabView` with Liquid Glass on iOS 26+). When adding chrome, follow the same `if #available(iOS 26.0, *)` pattern.

Single Swift package dependency: **FactoryKit** (`github.com/hmlongco/Factory`) — used for dependency injection. No other third-party packages.

## Build / Run / Test

Pure Xcode project (`IIP505.xcodeproj`), no Swift Package, no test target. Day-to-day work is `Cmd+R` / `Cmd+B` from Xcode (see `IIP505/doc/xcode-shortcuts.md`). From the CLI:

```bash
# Build for the simulator
xcodebuild -project IIP505.xcodeproj -scheme IIP505 -destination 'platform=iOS Simulator,name=iPhone 16' build

# Clean
xcodebuild -project IIP505.xcodeproj -scheme IIP505 clean
```

There is no test target yet — `xcodebuild test` will fail until one is added.

## Architecture

Clean Architecture with strict one-way dependencies: **Presentation → Domain ← Data**, wired together by **App/DI**. Source layout under `IIP505/`:

```
App/                  IIP505App.swift (entry point), DI/ (FactoryKit modules)
Presentation/         DesignSystem/, Common/, Components/, Splash/, Main/<Feature>/
Domain/               Entities/, Repositories/ (protocols only), UseCases/
Data/                 Network/ (APIClient, Endpoint), DTOs/, DataSources/Remote/, Repositories/
Core/Utils/           AppLogger, Color+Hex, formatters, toast plumbing
Core/Audio/           AudioPlayer protocol + AVAudioPlayerService
Resources/Fonts/      Bricolage Grotesque .ttf files (auto-bundled via PBXFileSystemSynchronizedRootGroup)
```

Cross-layer rules — these are enforced by the `ios-code-reviewer` subagent (invoke it after non-trivial Swift edits):

- **Presentation** must not import or reference anything in `Data/`. ViewModels go through UseCases — never call a Repository or DataSource directly. ViewModels should avoid `import SwiftUI` where practical; some existing ones (e.g. `HomeViewModel`) still import it for `Color` on UI-metadata structs — that is a known soft spot, not a green light to do more of it.
- **Domain** is pure Swift: Entities are `Sendable` structs, Repositories are protocols only, UseCases conform to `UseCase` (`Input: Sendable`, `Output: Sendable`). No imports of Data or Presentation.
- **Data** depends on Domain (to implement Repository protocols) but never on Presentation. DTOs own a `toDomain()` mapper.

### Dependency injection (FactoryKit)

`App/DI/` contains `Container` extensions split by concern — **add new dependencies to the module that matches their layer rather than creating a new container**:

```
ServiceModule.swift      // APIClient (singleton)
PlatformModule.swift     // AudioPlayer / AVAudioPlayerService (singleton)
RepositoryModule.swift   // Repository impls
UseCaseModule.swift      // UseCases
NavigationModule.swift   // AppCoordinator + one Router per tab (.shared)
ViewModelModule.swift    // All ViewModels, @MainActor
```

Per-tab `Router`s are registered as `.shared` factories so navigation state survives tab switches. `APIClient` and `AudioPlayer` are `.singleton`. ViewModels are transient factories; those that need runtime arguments use `ParameterFactory` (e.g. `scenarioDetailViewModel(id)`, `quizViewModel(introAudio)`).

Resolve from views with `@Injected(\.foo)` or `Container.shared.foo()`. There is no `AppDIContainer` / `SceneDIContainer` — that pattern was removed when FactoryKit was introduced (the empty `AISpeakingSceneDIContainer.swift` is a leftover).

### Navigation

Two layers:

1. **App-level** — `AppCoordinator` (`Presentation/Main/Navigation/`) holds the global `Stage` (`splash` / `main`) and global modals (`sheet`, `cover`) keyed by `AppModal`. `AppCoordinatorView` is the root view installed in `IIP505App` and switches on `coordinator.stage`. Use `coordinator.present(.someModal, as: .cover)` for paywall-style fullscreen modals.
2. **Feature-level** — Each tab owns a `Router<R: Routable>` with `path` (NavigationStack), `sheet`, and `cover`. `RouterView<R, Root>` embeds a `NavigationStack(path:)` and wires the destination builder; each feature provides a `<Feature>CoordinatorView` that injects its router via `@Injected(\.featureRouter)` and maps `<Feature>Route` cases to destinations (resolving the destination's ViewModel inline via `Container.shared`). The route enum (`HomeRoute`, `ExploreRoute`, `ReportRoute`, `AISpeakingRoute`) conforms to `Routable` (`Hashable & Identifiable where ID == Self`).

`AISpeakingFlow` (`Presentation/Main/AISpeaking/AISpeakingFlow.swift`) declaratively models the ordered step sequence for the AI-speaking experience and chooses different orderings depending on the entry tab — use `nextStep(after:)` rather than hard-coding the next route in the calling view.

The tab bar lives in `MainTabView` and auto-hides when the active tab's router has a non-empty `path` (so pushed screens go fullscreen). On iOS 26+ this is native `TabView` chrome; on iOS 18–25 the custom `PillTabBar` is attached as a `safeAreaInset` via `LegacyTabBarHost`.

### ViewModel + View pattern

The project uses `@Observable` (not `ObservableObject` / `@Published`):

```swift
@MainActor @Observable final class XxxViewModel: BaseViewModel {
    private(set) var state: ViewState<T> = .idle   // expose mutating state as private(set)
    // dependencies injected via init (or resolved by ViewModelModule's factory closure)
}

struct XxxView: View {
    @State private var viewModel: XxxViewModel     // not @StateObject

    init(viewModel: XxxViewModel) {
        _viewModel = State(initialValue: viewModel)
    }
}
```

`BaseViewModel` is just `@MainActor protocol BaseViewModel: AnyObject` — a marker that pins conformers to the main actor. `ViewState<T>` is `idle | loading | loaded(T) | error(String)`; Views must handle all four cases. ViewModels should be `final class`.

### Networking

`APIClient` is an `actor` conforming to `APIClientProtocol`, registered as `.singleton` in `ServiceModule` with `baseURL = https://dummyjson.com`. Endpoints conform to `Endpoint` — typically built via `APIEndpoint(path:method:queryItems:...)`. Errors normalize to `NetworkError` (`.transport`, `.invalidResponse`, `.http`, `.decoding`, `.invalidURL`). Data-layer types crossing actor boundaries are marked `nonisolated struct ... : Sendable`.

### Pagination convention

When a ViewModel paginates (see the sample `ProductViewModel`), it exposes `private(set) var isLoadingMore: Bool` and `private(set) var hasMore: Bool`, guards `loadMore()` with `hasMore && !isLoadingMore`, and on a `loadMore` error keeps the existing `.loaded` state rather than overwriting it with `.error`.

### Bottom sheets

Use the shared `.baseBottomSheet(...)` modifier from `Presentation/Components/BaseBottomSheetModifier.swift` rather than reaching for `.sheet { ... }` directly. It handles drag handle, optional title/subtitle header, optional primary/secondary `ShadowedButton` row, and auto-sizes via `presentationDetents([.height(measuredHeight)])` (or pass `fraction:` for a fixed detent). Multiple #Preview blocks at the bottom of the file demonstrate usage.

### Design system

- `Presentation/DesignSystem/AppColor.swift` — semantic color palette.
- `Presentation/DesignSystem/AppFont.swift` — Bricolage Grotesque wrappers (`AppFont.title3`, `AppFont.body`, …). Custom fonts are registered at launch via `AppFont.registerCustomFonts()` in `IIP505App.init`; .ttf files go in `IIP505/Resources/Fonts/` and are picked up automatically (project uses `PBXFileSystemSynchronizedRootGroup`).
- `Color(hex: "...")` is provided by `Core/Utils/Color+Hex.swift` for one-off hex codes.

### Audio

`Core/Audio/AudioPlayer` is an `@MainActor` protocol with `play(_ source: AudioSource) async throws` / `stop()`. The concrete implementation is `AVAudioPlayerService`, registered as a `.singleton` in `PlatformModule`. Inject it into ViewModels via the FactoryKit factory rather than instantiating directly.

## Conventions specific to this repo

- Some inline comments and TODO notes are in Vietnamese — preserve the original language when editing nearby code.
- `AppLogger` (`Core/Utils/AppLogger.swift`) exposes `network`, `app`, and `ui` `Logger` categories — prefer these over `print`.
- The `ios-code-reviewer` agent in `.claude/agents/` encodes the full layer-by-layer checklist; invoke it after non-trivial Swift edits.
- Assets live in `Assets.xcassets` and are referenced by name (`Image("ic_home")`, `Image("home_bg")`); see existing imagesets before adding new ones.

## Source of Truth (SoT) — spec & contract của sản phẩm
Sản phẩm có một **SoT riêng** (spec từng feature, contract API/DB/design, quyết định, tiếng Việt):
`github.com/Apero-Vibecode/vsl-app-iip505-languoso-sot`

**Cài 1 lần** (sau khi clone repo app):
```bash
scripts/setup-sot.sh   # clone SoT vào ../vsl-app-iip505-languoso-sot + bật auto-sync sau mỗi git pull
```
Từ đó mỗi `git pull` repo app sẽ **tự kéo SoT mới nhất** (qua git hook `post-merge`).
Kéo thủ công bất kỳ lúc nào: `scripts/sot-sync.sh`.

**Trước khi code feature `<x>`:** chạy `scripts/sot-sync.sh`, rồi ĐỌC từ SoT:
- `../vsl-app-iip505-languoso-sot/features/<x>/CLAUDE.md` — ngữ cảnh + spec + acceptance criteria
- `../vsl-app-iip505-languoso-sot/contracts/` — API (openapi.yaml) / DB / design tokens **(nguồn chuẩn)**
- `../vsl-app-iip505-languoso-sot/CONVENTIONS.md` — quy ước code

**Luật:** KHÔNG tự bịa API/spec/giá trị design — lấy từ SoT. Cần đổi contract → mở PR vào **repo SoT**
(PM duyệt), không tự sửa trong app rồi để lệch.
