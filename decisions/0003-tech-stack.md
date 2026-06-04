# 0003 — Tech stack & kiến trúc (thu thập từ app iOS)

- **Date:** 2026-06-04
- **Status:** accepted
- **Deciders:** thu thập từ code hiện có (`/private/tmp/languoso-app-src`, bundle `IIP505`, tên sản phẩm "Languoso")
- **Source:** đợt backfill SoT một lần từ codebase iOS hiện có (`CLAUDE.md`, `Podfile`, `IIP505/doc/*`, source dưới `IIP505/`)

## Decision
Sản phẩm ("English Tutor" / **Languoso**, id nội bộ **IIP505**) được phát hành dưới dạng **app iOS
native** xây bằng **SwiftUI + Swift Concurrency**, theo **Clean Architecture** với phụ thuộc layer
một chiều nghiêm ngặt, được wire bằng dependency injection **FactoryKit**.

## Stack (những gì code thực sự dùng)

**Ngôn ngữ / nền tảng**
- Swift 5.0, **SwiftUI** (`@Observable`, không phải `ObservableObject`), Swift Concurrency (`async/await`, actors).
- Deployment target **iOS 17.6 / 18.0**; app **rẽ nhánh tại runtime cho iOS 26+** (Liquid Glass `TabView`, `SpeechAnalyzer`, `.glassEffect`) qua `if #available(iOS 26.0, *)` — nhánh legacy cho iOS 18–25. (src: `IIP505/CLAUDE.md`, `MainTabView.swift`, `App/DI/UtilModule.swift`)
- Project Xcode thuần (`IIP505.xcodeproj`) + workspace CocoaPods. Không có manifest SPM, **chưa có test target**. (src: `IIP505/CLAUDE.md`)

**Kiến trúc — Clean Architecture, phụ thuộc một chiều: Presentation → Domain ← Data**, được wire bởi App/DI.
- `Domain/` — Swift thuần: `Entities/` (struct/enum Sendable), `Repositories/` (chỉ protocol), `UseCases/` (tuân theo `UseCase` với `Input/Output: Sendable`).
- `Data/` — `Repositories/` hiện thực các protocol Domain bằng cách gọi SDK; `Mappers/` biến DTO của SDK thành Domain entity (`toDomain()`). Phụ thuộc Domain, không bao giờ phụ thuộc Presentation.
- `Presentation/` — SwiftUI View + ViewModel `@MainActor @Observable`; ViewModel chỉ gọi UseCase, không bao giờ gọi Data. `ViewState<T>` = `idle | loading | loaded(T) | error(String)`.
- `Core/` — phần xuyên suốt: `Audio/`, `Speech/`, `MascotModel/`, `Network/`, `Utils/`.
(src: `IIP505/CLAUDE.md`; quy tắc layer được áp dụng bởi subagent `ios-code-reviewer` trong `.claude/agents/`)

**Dependency injection — FactoryKit** (`github.com/hmlongco/Factory`, dependency SPM duy nhất).
- Các extension Container trong `App/DI/` được chia theo layer: `ServiceModule` (SDK `ApeClient`, `TokenStore` — singleton), `RepositoryModule`, `UseCaseModule`, `NavigationModule` (`AppCoordinator` + `Router` theo từng tab dưới dạng `.shared`), `ViewModelModule` (transient, `@MainActor`), `UtilModule` (chọn STT/TTS). Resolve qua `@Injected(\.foo)` / `Container.shared.foo()`. (src: `App/DI/*.swift`)

**Backend / networking — qua Apero SDK, không tự viết tay.**
- Toàn bộ HTTP đi qua **`AperoServiceKitSwift`** (`ApeClient` với các namespace có kiểu `sdk.auth`, `sdk.learning`, `sdk.explore`, `sdk.upload`). Repository gọi SDK; trong code live **không có `APIClient` actor / kiểu `Endpoint` / dummyjson** (file `CLAUDE.md` gốc mô tả những thứ đó đã **lỗi thời** — nó mô tả một trạng thái sample cũ hơn). (src: `App/SDK/SDKContainer.swift`, `Data/Repositories/*`)
- Base URL (DEV): `https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/`. URL prod chưa được định nghĩa (đổi trong `SDKContainer.baseURL`). Toàn bộ HTTP contract nằm ở `IIP505/doc/MOBILE_API_INTEGRATION.md`. (src: `SDKContainer.swift:15`)
- Auth: đăng nhập ẩn danh bằng **device-id → Bearer JWT** (`accessToken` + `refreshToken`). Khi gặp `ERR108`, SDK tự refresh qua `POST /auth/refresh`; nếu refresh thất bại thì âm thầm đăng nhập lại bằng `deviceId`; token được lưu bền trong **Keychain** (`TokenStorage`) + RAM (`TokenStore`). (src: `SDKContainer.makeTokenRefresher`)
- **Sơ đồ ký request** (`x-api-signature`/`x-api-timestamp`/`x-api-bundleid`, RSA trên `{ts}@@@{apiKey}`) được xử lý bên trong SDK; **hiện tại là tùy chọn** ở phía server (chỉ bắt buộc khi `SIGNATURE_REQUIRED=true`). (src: `MOBILE_API_INTEGRATION.md` §9)

**Các SDK third-party chính (CocoaPods)** — (src: `Podfile`, `Podfile.lock`)
- **RevenueCat 5.47.0 + RevenueCatUI** — paywall subscription / IAP / entitlement ("pro"). Điều khiển `Presentation/Paywall/*`.
- **Adjust 5.5.0** (+ AdjustSignature) — attribution / theo dõi install; prompt ATT lúc khởi động; Adjust id được đồng bộ vào RevenueCat. (src: `Tracking/AdjustManager.swift`)
- **AperoServiceKitSwift** — API client nội bộ (như trên).
- **FactoryKit** — DI (SPM).

**Media / AI on-device (không backend) — framework của Apple** (src: `Core/`)
- **Speech-to-text**: `SpeechAnalyzer`/`SpeechTranscriber` trên iOS 26+, `SFSpeechRecognizer` trên bản cũ hơn. (`Core/Speech/`)
- **Text-to-speech**: `AVSpeechSynthesizer` (`AVSpeechSynthsizerService`); phát audio TTS từ URL remote khi có. (`Core/Audio/`)
- **Mascot 3D**: model GLB qua SceneKit (`MascotGLBView`/`Controller`) với **lipsync on-device** điều khiển bởi G2P từ CMU Pronouncing Dictionary (`cmudict.txt`, bộ 15 viseme). (`Core/MascotModel/`)
- **Swift Charts** cho các biểu đồ trên dashboard Report. (src: `IIP505/doc/swift-charts-barmark.md`, `Presentation/Components/*Chart*.swift`)

**Design system**
- Font tùy chỉnh **Bricolage Grotesque** (4 weight), được đăng ký lúc khởi động qua CoreText. Màu semantic + brand nằm trong asset catalog; bảng màu component hardcode trong `AppColor`. Chỉ light-mode ở mức token. (src: `Presentation/DesignSystem/AppColor.swift`, `AppFont.swift`)

## Consequences
- Công việc mới tuân theo Clean Architecture + FactoryKit; **thêm dependency vào DI module đúng với layer của nó**, resolve bằng `@Injected`. Xem `CONVENTIONS.md`.
- Networking được **trung gian qua SDK** — feature không bao giờ tự viết URL; chúng gọi Repository → UseCase. Endpoint mới đến dưới dạng method của SDK; HTTP contract nằm ở `contracts/api/openapi.yaml` (thu thập từ `MOBILE_API_INTEGRATION.md`).
- File `CLAUDE.md` gốc của app đã lỗi thời (dummyjson / `APIClient` tự viết tay); hãy tin quyết định này + các contract đã thu thập hơn là tin nó cho tới khi file đó được cập nhật lại.
- Chưa có test target — các acceptance criteria trong feature spec chưa được gate bằng máy.

## Provenance
Thu thập từ code thật, không phải từ một quyết định trên Discord. Các tuyên bố trích dẫn đường dẫn nguồn dưới
`/private/tmp/languoso-app-src`. PM nên rà soát lại trước khi coi là chính thức.
