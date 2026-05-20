# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

`AperoServiceKitSwift` is an iOS/macOS SPM library wrapping Apero's inhouse Qwen API. It ships as either Swift source (SPM) or a binary XCFramework. Platforms: iOS 16+, macOS 13+. Swift tools 5.10, Swift 6 strict concurrency aware. Documentation comments in source are in Vietnamese — preserve that style when editing.

## Commands

```bash
# Test
swift test
swift test --filter AperoServiceKitSwiftTests/testConfigBuildsDefaultHeaders   # single test

# Build (debug / release)
swift build
swift build -c release

# Closed-source distribution: produces build/AperoServiceKitSwift.xcframework
./Scripts/build-xcframework.sh
```

The XCFramework script archives twice (`generic/platform=iOS` and `generic/platform=iOS Simulator`) with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`, then runs `xcodebuild -create-xcframework`. It pipes through `xcbeautify` (install via Homebrew if missing).

## Architecture

Public surface is intentionally small. Only `Core/` and `Models/` types, plus `RetryPolicy` and `MultipartPart`, are `public`. Everything in `Networking/` and `Streaming/` is internal.

```
Sources/AperoServiceKitSwift/
├── Core/         Public API: QwenClient, QwenConfig, QwenError
├── Models/       Public DTOs: ChatMessage, ChatCompletion, Models
├── Networking/   Internal: HTTPClient, Endpoint, *Uploader, MultipartFormData, RetryPolicy, TimestampManager
└── Streaming/    Internal: SSEParser
```

### Request flow (single source of truth)

All network paths funnel through `HTTPClient` → `Endpoint.makeRequest(config:streaming:timestamp:)` → `QwenConfig.buildHeaders(extra:timestamp:)`. When adding new client methods, always go through this chain — never build `URLRequest` directly. The chain centralizes:

- **Header merging** governed by `HeaderMode` (`.merge` injects `Authorization: Bearer`, `X-App-Name`, `Content-Type`, `Accept`; `.customOnly` uses caller headers verbatim).
- **Per-request override precedence**: `extraHeaders` always wins over defaults and over the injected timestamp header.
- **Timestamp injection** under the header name from `TimestampConfig` (only if the caller did not already set it).
- **Streaming flag** forces `Accept: text/event-stream` and uses `streamTimeoutInterval` instead of `timeoutInterval`.

### Three transports

1. **Standard JSON** (`HTTPClient.send` / `sendRaw`) — `URLSession.data(for:)`. All GET/POST/PUT/PATCH/DELETE helpers on `QwenClient` use this.
2. **Streaming SSE** (`HTTPClient.bytes(for:)` → `SSEParser.chunks(from:)`) — used by `streamChat*`. Parses `data: ...` lines, terminates on `data: [DONE]`. The parser converts cancellation into `QwenError.cancelled`.
3. **Multipart upload** — split into:
   - `ForegroundUploader` over `URLSession` with delegate-based progress.
   - `BackgroundUploader` over `URLSessionConfiguration.background(withIdentifier:)`. Multipart body is written to `tmp/` (background session requires `uploadTask(with:fromFile:)`), continuations are stored keyed by `task.taskIdentifier`, and the delegate resumes them. iOS may relaunch the app to deliver events.

### Retry semantics

All uploads go through `HTTPClient.withRetry(policy:operation:)`. `RetryPolicy.shouldRetry` is the authoritative table:

| Error | Retry |
|---|---|
| `.transport`, `.server` 5xx, non-`QwenError` | yes |
| `.server` 4xx | no |
| `.cancelled`, `.decodingFailed`, `.encodingFailed`, `.malformedStream`, `.invalidURL`, `.backgroundSessionNotConfigured` | no |

Each retry attempt rebuilds the request (so a freshly refreshed timestamp is picked up). Progress callbacks reset to ~0 on retry because the underlying `URLSession` task restarts from byte 0 — surface this in the UI as "retrying" rather than treating it as a regression.

### Background upload contract

Enabled only when `QwenConfig.backgroundSessionIdentifier` is set (Apple requires app-unique, e.g. `"vn.apero.MyApp.qwenkit.bg"`). The host app **must** wire the AppDelegate hook and forward to `QwenClient.handleBackgroundEvents(identifier:completionHandler:)`; otherwise the system completion handler is never invoked. Calling a `backgroundUpload*` method without an identifier throws `.backgroundSessionNotConfigured`. Background sessions cannot be mocked via `URLProtocol` — integration testing requires a real device.

### Timestamp sync

If `TimestampConfig` is supplied, `QwenClient.init` fires a detached pre-warm fetch. `TimestampManager` caches the value and falls back to `Date().timeIntervalSince1970 * 1000` on miss/failure. `refreshTimestamp()` / `currentTimestamp()` are exposed for callers that need to re-sync after returning from background.

## Conventions for adding endpoints

The generic `get/post/put/patch/delete` (plus `*Raw` and `*RawData` variants) already cover most needs. Only add a named wrapper when the endpoint deserves a typed DTO and helper signature. New wrappers should:

1. Define request/response Codable types in `Models/`.
2. Build via `makeJSONEndpoint(...)` (Codable body) or construct an `Endpoint` directly for raw `Data` bodies.
3. Call `http.send` / `http.sendRaw` / `http.foregroundUpload` / `http.backgroundUpload` — do not bypass `HTTPClient`.

Streaming endpoints follow `streamChat`'s pattern: build an `Endpoint`, call `http.bytes(for:)`, feed into a parser that yields into an `AsyncThrowingStream`, and provide closure + Combine wrappers around the async/await primitive.

## Testing notes

`@testable import AperoServiceKitSwift` is used so tests can hit internal symbols like `QwenConfig.buildHeaders`. Mock the network with `URLProtocol` injection via `QwenConfig.sessionConfiguration`. Background uploads cannot be unit-tested this way.
