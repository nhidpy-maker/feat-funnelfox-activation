# 0003 — Tech stack & architecture (harvested from the iOS app)

- **Date:** 2026-06-04
- **Status:** accepted
- **Deciders:** harvested from existing code (`/private/tmp/languoso-app-src`, bundle `IIP505`, product name "Languoso")
- **Source:** one-time SoT backfill of the existing iOS codebase (`CLAUDE.md`, `Podfile`, `IIP505/doc/*`, source under `IIP505/`)

## Decision
The product ("English Tutor" / **Languoso**, internal id **IIP505**) ships as a **native iOS
app** built with **SwiftUI + Swift Concurrency**, in **Clean Architecture** with strict
one-way layer dependencies, wired by **FactoryKit** dependency injection.

## Stack (what the code actually uses)

**Language / platform**
- Swift 5.0, **SwiftUI** (`@Observable`, not `ObservableObject`), Swift Concurrency (`async/await`, actors).
- Deployment target **iOS 17.6 / 18.0**; the app **branches at runtime for iOS 26+** (Liquid Glass `TabView`, `SpeechAnalyzer`, `.glassEffect`) via `if #available(iOS 26.0, *)` — legacy path for iOS 18–25. (src: `IIP505/CLAUDE.md`, `MainTabView.swift`, `App/DI/UtilModule.swift`)
- Pure Xcode project (`IIP505.xcodeproj`) + CocoaPods workspace. No SPM manifest, **no test target** yet. (src: `IIP505/CLAUDE.md`)

**Architecture — Clean Architecture, one-way deps: Presentation → Domain ← Data**, wired by App/DI.
- `Domain/` — pure Swift: `Entities/` (Sendable structs/enums), `Repositories/` (protocols only), `UseCases/` (conform to `UseCase` with `Input/Output: Sendable`).
- `Data/` — `Repositories/` implement Domain protocols by calling the SDK; `Mappers/` turn SDK DTOs into Domain entities (`toDomain()`). Depends on Domain, never Presentation.
- `Presentation/` — SwiftUI Views + `@MainActor @Observable` ViewModels; ViewModels call UseCases only, never Data. `ViewState<T>` = `idle | loading | loaded(T) | error(String)`.
- `Core/` — cross-cutting: `Audio/`, `Speech/`, `MascotModel/`, `Network/`, `Utils/`.
(src: `IIP505/CLAUDE.md`; layer rules enforced by the `ios-code-reviewer` subagent in `.claude/agents/`)

**Dependency injection — FactoryKit** (`github.com/hmlongco/Factory`, the only SPM dep).
- `App/DI/` Container extensions split by layer: `ServiceModule` (SDK `ApeClient`, `TokenStore` — singletons), `RepositoryModule`, `UseCaseModule`, `NavigationModule` (`AppCoordinator` + per-tab `Router` as `.shared`), `ViewModelModule` (transient, `@MainActor`), `UtilModule` (STT/TTS selection). Resolve via `@Injected(\.foo)` / `Container.shared.foo()`. (src: `App/DI/*.swift`)

**Backend / networking — via the Apero SDK, not hand-rolled.**
- All HTTP goes through **`AperoServiceKitSwift`** (`ApeClient` with typed namespaces `sdk.auth`, `sdk.learning`, `sdk.explore`, `sdk.upload`). Repositories call the SDK; there is **no `APIClient` actor / `Endpoint` type / dummyjson** in the live code (the root `CLAUDE.md` describing those is **stale** — it documents an earlier sample state). (src: `App/SDK/SDKContainer.swift`, `Data/Repositories/*`)
- Base URL (DEV): `https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/`. Prod URL not yet defined (change in `SDKContainer.baseURL`). The full HTTP contract is `IIP505/doc/MOBILE_API_INTEGRATION.md`. (src: `SDKContainer.swift:15`)
- Auth: anonymous **device-id login → Bearer JWT** (`accessToken` + `refreshToken`). On `ERR108` the SDK auto-refreshes via `POST /auth/refresh`; on refresh failure it silently re-logs-in by `deviceId`; tokens persisted in **Keychain** (`TokenStorage`) + RAM (`TokenStore`). (src: `SDKContainer.makeTokenRefresher`)
- Request **signature scheme** (`x-api-signature`/`x-api-timestamp`/`x-api-bundleid`, RSA over `{ts}@@@{apiKey}`) handled inside the SDK; **currently optional** server-side (enforced when `SIGNATURE_REQUIRED=true`). (src: `MOBILE_API_INTEGRATION.md` §9)

**Key third-party SDKs (CocoaPods)** — (src: `Podfile`, `Podfile.lock`)
- **RevenueCat 5.47.0 + RevenueCatUI** — subscription paywalls / IAP / entitlement ("pro"). Drives `Presentation/Paywall/*`.
- **Adjust 5.5.0** (+ AdjustSignature) — attribution / install tracking; ATT prompt at launch; Adjust id synced into RevenueCat. (src: `Tracking/AdjustManager.swift`)
- **AperoServiceKitSwift** — the in-house API client (above).
- **FactoryKit** — DI (SPM).

**On-device media / AI (no backend) — Apple frameworks** (src: `Core/`)
- **Speech-to-text**: `SpeechAnalyzer`/`SpeechTranscriber` on iOS 26+, `SFSpeechRecognizer` on older. (`Core/Speech/`)
- **Text-to-speech**: `AVSpeechSynthesizer` (`AVSpeechSynthsizerService`); remote TTS audio URLs played when provided. (`Core/Audio/`)
- **3D Mascot**: GLB model via SceneKit (`MascotGLBView`/`Controller`) with **on-device lipsync** driven by the CMU Pronouncing Dictionary G2P (`cmudict.txt`, 15-viseme set). (`Core/MascotModel/`)
- **Swift Charts** for the Report dashboard charts. (src: `IIP505/doc/swift-charts-barmark.md`, `Presentation/Components/*Chart*.swift`)

**Design system**
- Custom font **Bricolage Grotesque** (4 weights), registered at launch via CoreText. Semantic + brand colors in the asset catalog; component palettes hardcoded in `AppColor`. Light-mode only at the token level. (src: `Presentation/DesignSystem/AppColor.swift`, `AppFont.swift`)

## Consequences
- New work follows Clean Architecture + FactoryKit; **add deps to the DI module matching their layer**, resolve with `@Injected`. See `CONVENTIONS.md`.
- Networking is **SDK-mediated** — features never write URLs; they call a Repository → UseCase. New endpoints arrive as SDK methods; the HTTP contract lives in `contracts/api/openapi.yaml` (harvested from `MOBILE_API_INTEGRATION.md`).
- The root app `CLAUDE.md` is out of date (dummyjson / hand-rolled `APIClient`); trust this decision + the harvested contracts over it until that file is refreshed.
- No test target exists — acceptance criteria in feature specs are not yet machine-gated.

## Provenance
Harvested from real code, not a Discord decision. Claims cite source paths under
`/private/tmp/languoso-app-src`. PM should curate before treating as canonical.
