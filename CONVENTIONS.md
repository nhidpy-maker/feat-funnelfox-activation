# CONVENTIONS.md — cách code được viết trong app này

Thu thập từ codebase iOS hiện có (`IIP505`, sản phẩm "Languoso"). Đây là những
quy tắc cụ thể mà dev/agent mới phải tuân theo để khớp với những gì đã có sẵn. Các
đường dẫn dẫn chứng theo ví dụ nằm dưới `/private/tmp/languoso-app-src/IIP505/`. Xem `decisions/0003-tech-stack.md`
để biết về stack và `IIP505/CLAUDE.md` cho ghi chú gốc của tác giả (lưu ý: phần
"dummyjson / APIClient" về networking trong file đó đã **lỗi thời** — networking giờ đi qua SDK).

## Quy tắc phân lớp (Clean Architecture — được thực thi bởi subagent `ios-code-reviewer`)
- **Phụ thuộc một chiều: Presentation → Domain ← Data**, được wiring bởi `App/DI`. Không bao giờ đi ngược.
- **Presentation không được import hay tham chiếu `Data/`.** ViewModel chỉ đi qua **UseCase** — không bao giờ gọi Repository hay DataSource trực tiếp. (vd: `Presentation/Main/Home/HomeViewModel.swift` inject `GetLessonsUseCase`, chứ không phải `LessonRepository`.)
  - ViewModel nên tránh `import SwiftUI` khi có thể. Một số (vd `HomeViewModel`) vẫn import nó để dùng `Color` trên các struct chứa UI-metadata — đây là một điểm yếu đã biết, không phải mẫu hình để mở rộng.
- **Domain là Swift thuần**: `Entities/` là các struct/enum `Sendable`; `Repositories/` chỉ là protocol; `UseCases/` tuân theo `UseCase` (`Input: Sendable`, `Output: Sendable`). Không import Data hay Presentation. (vd: `Domain/UseCases/UseCase.swift`, `Domain/Repositories/LessonRepository.swift`)
- **Data phụ thuộc Domain** (hiện thực các protocol Repository của nó), không bao giờ phụ thuộc Presentation. Mọi chuyển đổi DTO→entity nằm trong một **Mapper** có method `toDomain()`. (vd: `Data/Repositories/LessonRepositoryImpl.swift` + `Data/Mappers/LessonMapper.swift`)

## Bố cục file / thư mục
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
- Một feature dưới `Presentation/Main/<Feature>/` sở hữu: `<Feature>View.swift`, `<Feature>ViewModel.swift`, `<Feature>Route.swift`, `<Feature>CoordinatorView.swift`, `Components/`.
- Thả một file `.ttf` vào `Resources/Fonts/` và nó sẽ được bundle tự động (thư mục là một synchronized root group). Đăng ký các weight mới trong `AppFont.Weight`.

## Đặt tên
- ViewModel: `XxxViewModel`, **`final class`**, `@MainActor @Observable`, tuân theo `BaseViewModel` (một marker `@MainActor protocol … : AnyObject`). Lộ state thay đổi được ra ngoài dưới dạng `private(set)`. (vd: `ReportViewModel.swift`)
- View: `XxxView: View`, giữ VM dưới dạng **`@State private var viewModel`** (KHÔNG phải `@StateObject`), init bằng `_viewModel = State(initialValue:)`. Xử lý đủ cả bốn case của `ViewState`.
- Repository: protocol `XxxRepository` (Domain) + `XxxRepositoryImpl` (Data). UseCase: `VerbNounUseCase` (vd `GetDashboardUseCase`, `SubmitOnboardingUseCase`).
- Mapper: `XxxMapper` với static `toDomain(_:)` (và `toSDKRequest`/`toDTO` cho chiều đi ra).
- Domain entity vượt qua ranh giới actor/SDK: `nonisolated struct … : Sendable`.

## Dependency injection (FactoryKit)
- Đăng ký trong **DI module khớp với lớp của dependency**, đừng tạo container mới: `ServiceModule` (SDK client, token store — `.singleton`), `RepositoryModule`, `UseCaseModule`, `NavigationModule` (`AppCoordinator` + `Router` cho từng tab dạng `.shared` để nav sống sót qua các lần chuyển tab), `ViewModelModule` (transient, `@MainActor`), `UtilModule` (chọn platform/speech).
- Resolve từ một View bằng `@Injected(\.foo)` hoặc `Container.shared.foo()`. ViewModel cần tham số runtime thì dùng **`ParameterFactory`** (vd `scenarioDetailViewModel(id)`, `quizViewModel(introAudio)`).
- **Không có** `AppDIContainer`/`SceneDIContainer` (đã gỡ khi FactoryKit được đưa vào; file rỗng `AISpeakingSceneDIContainer.swift` là tàn dư — đừng hồi sinh nó).

## Networking (đi qua SDK — không bao giờ tự ghép URL)
- Mọi HTTP đi qua `ApeClient` của **`AperoServiceKitSwift`** (`sdk.auth.*`, `sdk.learning.*`, `sdk.explore.*`, `sdk.upload.*`), được resolve dưới dạng `.singleton` từ `ServiceModule`. Repository gọi nó và map kết quả. (vd: `Data/Repositories/SpeakingSessionRepositoryImpl.swift`)
- Base URL + closure token-refresh nằm trong `App/SDK/SDKContainer.swift`. Hợp đồng HTTP đầy đủ là `contracts/api/openapi.yaml` (thu thập từ `IIP505/doc/MOBILE_API_INTEGRATION.md`) — **tuân theo nó, đừng đoán host**.
- Endpoint của streaming session là **SSE**; map các event qua `SpeakingSessionMapper`. Các lượt audio được upload qua `sdk.upload.uploadFile(...)` (presigned S3 PUT), theo kiểu best-effort với retry exponential-backoff, fallback về text-only.

## Điều hướng (Navigation)
- **Cấp app**: `AppCoordinator` giữ một `Stage` toàn cục (`splash → onboarding → main`) và các modal toàn cục; `AppCoordinatorView` là root. **Paywall được present toàn cục** ở đây qua `paywallGate.presentedPlacement` (một `fullScreenCover`).
- **Cấp feature**: mỗi tab sở hữu một `Router<R: Routable>` (`path`/`sheet`/`cover`); `RouterView` nhúng `NavigationStack(path:)`; mỗi `<Feature>CoordinatorView` map các case `<Feature>Route` tới các destination (resolve VM của destination inline qua `Container.shared`). Các enum Route tuân theo `Routable` (`Hashable & Identifiable where ID == Self`).
- Có **3 tab**: Home, Explore, Report. Settings & Language **không phải tab** — chúng nằm trong stack của tab Report. Luồng AI-speaking (ScenarioDetail → Speaking → Quiz → Summary) được push trong stack của tab khởi nguồn; thứ tự các bước nằm trong `HomeCoordinatorView`/`ExploreCoordinatorView` (không có file `AISpeakingFlow.swift` riêng).
- Thanh tab tự ẩn khi `path` của router đang hoạt động không rỗng (các màn hình được push chiếm toàn màn hình).

## Phân nhánh theo runtime / platform
- Gate các chrome và API chỉ-iOS-26 bằng `if #available(iOS 26.0, *)`: `TabView` native + Liquid Glass / `.glassEffect` so với `PillTabBar` cũ (`LegacyTabBarHost`); `SpeechAnalyzer` (26+) so với `SFSpeechRecognizer` (cũ hơn), chọn trong `UtilModule`. Theo nhánh đã có sẵn, đừng thêm các lời gọi chỉ-26 không điều kiện mới.

## Giá trị design (không hardcode — lấy từ design system)
- Màu qua `AppColor.*` (semantic + ramp `AppColor.Brand` từ asset catalog; bảng màu theo component như `AppColor.Quiz`, `AppColor.Summary`). Hex một lần qua `Color(hex:)` (`Core/Utils/Color+Hex.swift`) chỉ khi không tránh được.
- Font qua `AppFont.*` (Bricolage Grotesque; `AppFont.title3`, `AppFont.body`, …) — chúng scale theo Dynamic Type.
- Spacing/radii/shadow hiện là **literal inline với một thang giá trị de-facto** (spacing 4/8/12/16/20/24; radius 8/12/16/20/24; drop shadow `black @ 0.05, y:4, radius 8–16`). Không có file constants trung tâm — xem `contracts/design/tokens.json` để biết thang đã được nắm bắt; ưu tiên các giá trị đó hơn là magic number mới.
- Bottom sheet: dùng modifier dùng chung `.baseBottomSheet(...)` (`Presentation/Components/BaseBottomSheetModifier.swift`), không dùng `.sheet { }` thô.
- Asset được tham chiếu theo tên (`Image("ic_home")`); kiểm tra `Assets.xcassets` trước khi thêm.
- **Độ phân giải ảnh (tránh mờ trên Retina):** ảnh bitmap (card/thumbnail) phải xuất ở **≥ 3× kích thước point** hiển thị (hoặc cấp đủ slot @2x/@3x, hoặc 1 ảnh lớn "Single Scale"). Ảnh nhỏ + chỉ slot 1x sẽ bị phóng to → **mờ**. Debug: `sips -g pixelWidth -g pixelHeight <file>` so với point-size × 3. (Bug từng gặp: `img_context_*` 135×180px hiển 165×220pt → mờ — xem `features/explore/spec.md`.)
- **`Image("name")` chỉ load asset bundled theo tên — KHÔNG load URL remote.** Ảnh từ server phải dùng `AsyncImage(url:)`. Đừng gộp `assetName` và remote URL vào một field rồi đưa vào `Image()`.

## Mẫu hình Async / state
- `ViewState<T>` cho các màn hình load; **VM phân trang** lộ ra `private(set) var isLoadingMore`/`hasMore`, gác `loadMore()` bằng `hasMore && !isLoadingMore`, và khi load-more lỗi thì giữ nguyên state `.loaded` hiện có.
- Retry các thao tác network dễ hỏng bằng **exponential backoff** (chấm điểm: 1+2 retry 2s/4s; upload audio: 3 retry 1s/2s/4s). Đừng bao giờ hiển thị kết quả zero/rỗng khi một lần retry có thể cứu được (vd: Summary không bao giờ render điểm 0; nó ở lại màn hình retry).
- Ưu tiên `AppLogger` (`Core/Utils/AppLogger.swift`, các category `network`/`app`/`ui`) hơn `print`. (Lưu ý: code paywall/onboarding vẫn còn các dòng debug `print("[Paywall] …")` lạc lõng — đừng sao chép kiểu đó.)

## Localization / nội dung (copy)
- Một số comment inline, TODO, và chuỗi loading/error hiển thị cho người dùng đang là **tiếng Việt** — giữ nguyên ngôn ngữ gốc khi sửa code lân cận (vd "Thử lại đánh giá", "Đang kết nối...").

## Kiểm thử (Testing)
- **Chưa có test target nào** (`xcodebuild test` sẽ fail). Hằng ngày dùng `Cmd+R`/`Cmd+B` trong Xcode. Tiêu chí nghiệm thu feature trong `features/<name>/spec.md` là cổng kiểm tra dự kiến nhưng **chưa được thực thi bằng máy** — hãy kiểm tra thủ công cho tới khi có test target.

## Placeholder / điểm yếu đã biết (đừng nhầm là thật, đừng mở rộng)
- Placeholder UI hardcode: `HomeViewModel.streak = 2`, `HomeViewModel.isPro = true`, `SettingViewModel.isPro = false`, language id mặc định `"US"`, nội dung Setting "You're using Pro Plan". Charts fallback về dữ liệu mock `.preview` khi API trả về rỗng.
- `RevenueCatManager.isPremium` có các dòng test-toggle bị comment — đảm bảo kiểm tra entitlement thật mới là cái được biên dịch vào.
- Re-target được hiện thực bằng cách **gọi lại endpoint onboarding**, không phải một API retarget riêng.
- Code chết/không dùng: một số `Home/Components/*SheetContent.swift`, `LearningPathAnimationDemo.swift`, `STTServiceStub`/`TTSServiceStub`, `SpeakingScore` (đã bị `SessionScore` thay thế), `AISpeakingSceneDIContainer.swift`.

## Phụ lục — quy ước engine logic (BA spec, thu từ `/private/tmp/languoso-logic-docs`)
> Áp dụng cho dev/agent hiện thực engine BE/AI (chấm điểm, learning-path, badge/streak). **Design intent, chưa ship** —
> đối chiếu `decisions/0004-learning-engine-logic.md` và `features/learning-path/spec.md`. Đây là quy ước nghiệp vụ, không phải code iOS.
- **Thang điểm nhất quán** — đừng trộn: item (vocab/phrase/mission/quiz) chấm **0 / 0.5 / 1.0**; dim D1–D6 **0.0–1.0** continuous;
  `L_score` **0–100**; `LessonScore` (card) là **Int**, `SessionScore` (sau session) là **Float**. Công thức trọng số cố định `0.25V + 0.25P + 0.50M`.
- **Mọi LLM call phải có fallback rule-based/deterministic** (timeout ~5–10s → retry → fallback). Không bao giờ để LLM fail chặn flow user.
  (vd: weekly review, init path, mascot intro, lesson scoring đều có nhánh fallback.)
- **LLM không sáng tác content text** trong learning-path — chỉ pick (Mode A) hoặc ráp element (Mode B); mọi item có `source_element_id`.
- **Pre-compute thay vì để LLM tính** các con số (available_options, progress_ratio, coverage) — tránh hallucinate; LLM chỉ *chọn*/diễn đạt.
- **Copy tiếng Việt giọng đồng hành** cho text hướng tới user (weekly suggestion, checkpoint name): xưng "mình/bạn"; TRÁNH từ tiêu cực
  (quá, chậm, không kịp, thất bại, tham vọng, vấn đề); DÙNG từ tích cực (cùng, thoải mái, vừa sức, đều, gợi ý). `cp_name` ≤40 ký tự, cấm số/dim-name/generic.
- **NCKH-citation discipline**: các ngưỡng (Lw=18, 3-lesson batch, max-2-lỗi feedback, CEFR jump 50/100/125) đều bám nghiên cứu —
  khi đổi số, ghi lại cơ sở (xem các bảng "NCKH"/"Pedagogy" trong tài liệu nguồn).
- **Hint luôn neo Topic Anchor, không neo câu user** (chống drift dồn) — nguyên tắc kiến trúc, không chỉ là tinh chỉnh prompt.
