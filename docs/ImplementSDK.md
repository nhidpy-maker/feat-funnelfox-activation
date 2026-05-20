# Tài liệu hướng dẫn tích hợp AperoServiceKitSwift

## 1. Cài đặt

### Swift Package Manager

```swift
// Package.swift
dependencies: [
    .package(path: "../AperoServiceKitSwift") // hoặc URL repo
]
```

## 2. Khởi tạo SDK

```swift
import AperoServiceKitSwift

// Cấu hình cơ bản
let config = ApeConfig(
    appName: "MyApp",
    baseURL: URL(string: "https://api.example.com")!,
    bundleId: Bundle.main.bundleIdentifier!
)

// Tạo client (dùng chung xuyên suốt app)
let client = ApeClient(config: config)
```

### Cấu hình đầy đủ

```swift
let config = ApeConfig(
    appName: "MyApp",
    baseURL: baseURL,
    bundleId: Bundle.main.bundleIdentifier,
    apiKey: "your-api-key",              // x-api-key header
    customHeaders: ["X-Custom": "val"],  // custom headers
    headerMode: .merge,                  // .merge hoặc .customOnly
    timeoutInterval: 60,                 // timeout request thường
    streamTimeoutInterval: 300,          // timeout SSE streaming
    tokenRefresher: { [weak self] refreshToken in
        // Tự gọi API refresh token từ server
        let (newAccess, newRefresh) = try await self?.refreshTokens(refreshToken)
        return (newAccess, newRefresh)
    },
    signatureProvider: { request in
        // Tạo chữ ký x-api-signature
        return generateSignature(request)
    }
)
```

---

## 3. Best Practice: Authentication / Login

### 3.1. Luồng đăng nhập hoàn chỉnh

```swift
actor AuthManager {
    private let client: ApeClient
    private let keychain: KeychainHelper // Tự triển khai
    
    init(client: ApeClient) {
        self.client = client
        self.keychain = KeychainHelper()
    }
    
    // Khôi phục session từ Keychain khi mở app
    func restoreSession() async {
        if let access = keychain.getAccessToken(),
           let refresh = keychain.getRefreshToken() {
            await client.config.tokenStore.update(access: access, refresh: refresh)
        }
    }
    
    // Đăng nhập với deviceId
    func login(deviceId: String) async throws -> User {
        let response = try await client.auth.login(deviceId: deviceId)
        
        // Lưu token vào Keychain
        keychain.saveAccessToken(response.accessToken)
        keychain.saveRefreshToken(response.refreshToken)
        
        // Cập nhật TokenStore
        await client.config.tokenStore.update(
            access: response.accessToken,
            refresh: response.refreshToken
        )
        
        return response.user
    }
    
    // Logout
    func logout() async {
        try? await client.auth.logout()
        await client.config.tokenStore.clear()
        keychain.clearTokens()
    }
}
```

### 3.2. Xử lý lỗi Authentication

```swift
func handleAuthError(_ error: Error) async {
    guard let apeError = error as? ApeError else { return }
    
    switch apeError {
    case .unauthorized(let code):
        // ERR15 hoặc ERR109 - Token không hợp lệ
        // XOÁ TOKEN và chuyển về màn login
        await client.config.tokenStore.clear()
        keychain.clearTokens()
        navigateToLogin()
        
    case .api(_, let errorCode, _, _):
        switch ApeErrorCode(rawValue: errorCode) {
        case .ERR108:
            // Token hết hạn - SDK TỰ ĐỘNG refresh nếu có tokenRefresher
            // Không cần xử lý thêm
            break
        case .ERR109:
            // Token invalid - phải login lại
            await logout()
        default:
            break
        }
        
    default:
        break
    }
}
```

### 3.3. Token Refresher (QUAN TRỌNG)

```swift
// ⚠️ KHÔNG gọi client.auth.refresh() trong này - gây infinite loop!
// Phải gọi trực tiếp API refresh từ URLSession

config.tokenRefresher = { [weak self] refreshToken in
    guard let self else { throw ApeError.unknown(message: "Self deallocated") }
    
    var request = URLRequest(url: baseURL.appendingPathComponent("/auth/refresh"))
    request.httpMethod = "POST"
    request.setValue("Bearer \(refreshToken)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    
    let (data, response) = try await URLSession.shared.data(for: request)
    
    guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
        throw ApeError.unauthorized(errorCode: "ERR109")
    }
    
    let decoded = try JSONDecoder().decode(RefreshResponse.self, from: data)
    return (decoded.accessToken, decoded.refreshToken)
}
```

### 3.4. Keychain Helper (tham khảo)

```swift
import Foundation

final class KeychainHelper {
    private let accessKey = "vn.apero.MyApp.accessToken"
    private let refreshKey = "vn.apero.MyApp.refreshToken"
    
    func saveAccessToken(_ token: String) {
        let data = Data(token.utf8)
        SecItemAdd([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: accessKey,
            kSecValueData as String: data
        ] as CFDictionary, nil)
    }
    
    func getAccessToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: accessKey,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        SecItemCopyMatching(query as CFDictionary, &result)
        
        return (result as? Data).flatMap { String(data: $0, encoding: .utf8) }
    }
    
    func clearTokens() {
        [accessKey, refreshKey].forEach { key in
            SecItemDelete([
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: key
            ] as CFDictionary)
        }
    }
}
```

---

## 4. Best Practice: Lesson Flow

### 4.1. ViewModel hoàn chỉnh

```swift
@MainActor
final class LessonViewModel: ObservableObject {
    private let client: ApeClient
    
    @Published var lessons: [Lesson] = []
    @Published var lessonDetail: LessonDetail?
    @Published var streamEvents: [LearningStreamEvent] = []
    @Published var isLoading = false
    @Published var error: ApeError?
    
    private var streamTask: StreamTask?
    
    init(client: ApeClient) {
        self.client = client
    }
    
    // MARK: - List Lessons
    
    func loadLessons() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            lessons = try await client.learning.listLessons()
        } catch {
            self.error = error as? ApeError
        }
    }
    
    // MARK: - Lesson Detail
    
    func loadLessonDetail(id: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            lessonDetail = try await client.learning.lessonDetail(id: id)
        } catch {
            self.error = error as? ApeError
        }
    }
    
    // MARK: - Start Lesson Session
    
    func startLesson(lessonId: String) async {
        do {
            // Bước 1: Tạo conversation
            let conversationId = try await client.learning.createConversation(lessonId: lessonId)
            
            // Bước 2: Bắt đầu streaming
            await startStreaming(conversationId: conversationId)
        } catch {
            self.error = error as? ApeError
        }
    }
    
    // MARK: - Streaming Session
    
    func startStreaming(conversationId: String, turn: SessionTurnRequest? = nil) async {
        streamEvents.removeAll()
        
        do {
            for try await event in client.learning.streamSession(
                conversationId: conversationId,
                turn: turn
            ) {
                handleStreamEvent(event)
            }
        } catch {
            self.error = error as? ApeError
        }
    }
    
    private func handleStreamEvent(_ event: LearningStreamEvent) {
        streamEvents.append(event)
        
        switch event {
        case .streamChunk(let content):
            // Append text vào chat bubble hiện tại
            appendToCurrentBubble(content)
            
        case .lessonTurn(let payload):
            // Turn hoàn tất, hiển thị hint/correction nếu có
            if let hint = payload.hint {
                showHint(hint)
            }
            
        case .ttsReady(let audioUrl):
            // Play audio từ CDN
            let fullURL = CDN.baseURL.appendingPathComponent(audioUrl)
            playAudio(url: fullURL)
            
        case .ttsError(let code, let reason, let retryable):
            // Lỗi TTS - KHÔNG block UX, fallback sang text
            print("TTS error: \(code) - \(reason)")
            
        case .streamEnd(let text, let audioUrl, let isFinished, let quizIds):
            // Turn kết thúc
            if isFinished {
                // Hiển thị màn quiz
                navigateToQuiz(quizIds: quizIds)
            }
            
        case .error(let message):
            // Lỗi fatal - đóng stream
            self.error = ApeError.unknown(message: message)
            
        @unknown default:
            break // Forward compatibility
        }
    }
    
    // MARK: - Quiz Evaluation
    
    func submitQuiz(conversationId: String, answer: UserAnswer) async throws -> QuizEvalResponse {
        let request = QuizEvalRequest(answer: answer)
        return try await client.learning.quizEval(conversationId: conversationId, request: request)
    }
    
    // MARK: - Score Lesson
    
    func finishLesson(conversationId: String) async throws -> LessonScore {
        let score = try await client.learning.scoreLesson(conversationId: conversationId)
        
        // Nếu đã học đủ 3 lesson, gọi overall scoring
        if shouldScoreOverall() {
            _ = try await client.learning.scoreOverall()
        }
        
        return score
    }
    
    // MARK: - Cleanup
    
    func cancelStreaming() {
        streamTask?.cancel()
        streamTask = nil
    }
    
    deinit {
        cancelStreaming()
    }
}
```

### 4.2. SwiftUI View mẫu

```swift
struct LessonListView: View {
    @StateObject private var viewModel: LessonViewModel
    @State private var selectedLesson: Lesson?
    
    init(client: ApeClient) {
        _viewModel = StateObject(wrappedValue: LessonViewModel(client: client))
    }
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    List(viewModel.lessons) { lesson in
                        LessonRow(lesson: lesson)
                            .onTapGesture {
                                selectedLesson = lesson
                            }
                    }
                }
            }
            .navigationTitle("Lessons")
            .task {
                await viewModel.loadLessons()
            }
            .sheet(item: $selectedLesson) { lesson in
                LessonDetailView(lesson: lesson, client: viewModel.client)
            }
        }
    }
}

struct LessonRow: View {
    let lesson: Lesson
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(lesson.scenario.name)
                    .font(.headline)
                Text(lesson.topic.name)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if lesson.status == .completed {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else if lesson.status == .locked {
                Image(systemName: "lock.fill")
                    .foregroundColor(.gray)
            }
        }
    }
}
```

### 4.3. Streaming View (Chat interface)

```swift
struct SessionView: View {
    let conversationId: String
    @StateObject private var viewModel: SessionViewModel
    
    init(conversationId: String, client: ApeClient) {
        self.conversationId = conversationId
        _viewModel = StateObject(wrappedValue: SessionViewModel(client: client))
    }
    
    var body: some View {
        VStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(viewModel.messages) { message in
                        ChatBubble(message: message)
                    }
                }
                .padding()
            }
            
            if viewModel.isStreaming {
                ProgressView()
                    .padding()
            }
        }
        .task {
            await viewModel.startSession(conversationId: conversationId)
        }
        .onDisappear {
            viewModel.cancelSession()
        }
    }
}
```

---

## 5. Error Handling Pattern

```swift
func safeAPICall<T>(_ operation: () async throws -> T) async throws -> T {
    do {
        return try await operation()
    } catch let error as ApeError {
        switch error {
        case .unauthorized(let code):
            // Clear tokens, redirect login
            await handleUnauthorized()
            throw error
            
        case .api(_, let errorCode, let message, _):
            switch ApeErrorCode(rawValue: errorCode) {
            case .ERR107:
                throw AppError.lessonLocked(message)
            case .ERR18:
                throw AppError.rateLimited
            case .ERR16:
                throw AppError.validationFailed(message)
            case .ERR108:
                // SDK tự handle, retry sẽ xảy ra
                return try await operation()
            default:
                throw AppError.backendError(errorCode, message)
            }
            
        case .transport:
            throw AppError.noConnection
            
        case .cancelled:
            throw AppError.cancelled
            
        default:
            throw AppError.unknown(error.localizedDescription)
        }
    } catch {
        throw AppError.unknown(error.localizedDescription)
    }
}
```

---

## 6. Checklist triển khai

| Hạng mục | Trạng thái |
|---|---|
| Persist token vào Keychain | ✅ |
| Restore token khi mở app | ✅ |
| Config `tokenRefresher` (không gọi `client.auth.refresh()`) | ✅ |
| Handle `.unauthorized` → clear token → redirect login | ✅ |
| Cancel stream khi view disappear | ✅ |
| UI update từ stream phải `@MainActor` | ✅ |
| Handle TTS error/timeout (non-fatal) | ✅ |
| Presigned URL expire → retry upload | ✅ |
| Test với `URLProtocol` mock | ✅ |

---

## 7. Cấu trúc gợi ý trong App

```
MyApp/
├── Services/
│   ├── APIManager.swift          // Singleton ApeClient
│   ├── AuthManager.swift         // Login/Logout/Token management
│   └── KeychainHelper.swift      // Token persistence
├── ViewModels/
│   ├── AuthViewModel.swift
│   ├── LessonListViewModel.swift
│   ├── LessonDetailViewModel.swift
│   └── SessionViewModel.swift    // Streaming
├── Views/
│   ├── LoginView.swift
│   ├── LessonListView.swift
│   ├── LessonDetailView.swift
│   └── SessionView.swift         // Chat interface
└── Models/
    └── AppError.swift            // App-specific error enum
```

---

**Lưu ý quan trọng:**
- Luôn dùng chung 1 instance `ApeClient` xuyên suốt app
- Không gọi `client.auth.refresh()` trong `tokenRefresher` (gây infinite loop)
- Cancel stream khi view bị destroy để tránh memory leak
- TTS errors/timeout là non-fatal, không block UX
