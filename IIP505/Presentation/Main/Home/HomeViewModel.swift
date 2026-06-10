//
//  HomeViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 07-05-2026.
//

import Observation
import OSLog
import SwiftUI
import FactoryKit

// MARK: - Models

struct LessonScoreDetail {
    let overallScore: Double
    let skills: [SkillProgress]
}

struct LearningPathItem: Identifiable {
    let id: String
    let title: String
    let category: String
    let subcategory: String
    let state: LearningPathItemState
    let scoreDetail: LessonScoreDetail?
    let checkpoint: LessonCheckpoint?
}

/// Một lượt ăn mừng checkpoint vừa đạt (Home v2). Bắt nguồn từ `LessonCheckpoint`
/// có `justAchieved == true`. `id` = lesson id để định danh trong hàng đợi.
struct CheckpointCelebration: Identifiable, Equatable {
    let id: String
    let number: Int
    let message: String
    let type: LessonCheckpointType

    /// Nhãn "CHECKPOINT 0X" (số có đệm 0 khi < 10).
    var formattedNumber: String { String(format: "%02d", number) }
}

enum AssessmentLevel {
    case good
    case medium
    case bad

    var color: Color {
        switch self {
        case .good: Color(hex: "16D38E")
        case .medium: Color(hex: "EFAA28")
        case .bad: Color(hex: "E24646")
        }
    }
}

enum LearningPathItemState {
    case completed(AssessmentLevel)
    case current
    case locked

    var circleColor: Color {
        switch self {
        case .completed(let level): level.color
        case .current: AppColor.Brand.primary
        case .locked: AppColor.LearningPath.locked
        }
    }

    var titleColor: Color {
        switch self {
        case .completed(let level): level.color
        case .current: AppColor.Brand.primary
        case .locked: AppColor.textTertiary
        }
    }

    var icon: String {
        switch self {
        case .completed: "ic_lesson_star"
        case .current: "ic_lesson_play"
        case .locked: "ic_lesson_locked"
        }
    }
}

// MARK: - ViewModel

@MainActor
@Observable
class HomeViewModel: BaseViewModel {
    /// Điểm đến sau khi tap một lesson `current`: học mới hay tiếp tục chấm điểm (pendingScore).
    enum LessonEntry {
        case newLesson(id: String)
        case resumeScoring(conversationId: String)
    }

    var streak: Int = 2
    var isPro: Bool = true
    private(set) var weeklyTarget: WeeklyTarget?
    private(set) var state: ViewState<[LearningPathItem]> = .idle

    /// Đang fetch lesson detail sau khi tap để quyết định nhánh điều hướng.
    private(set) var isResolvingLesson = false
    private(set) var resolveError: String?

    /// Overlay ăn mừng đang hiển thị (Home v2). `nil` = không có gì để ăn mừng.
    private(set) var currentCelebration: CheckpointCelebration?
    /// Hàng đợi các checkpoint còn lại khi đạt nhiều mốc cùng lúc — hiện lần lượt theo thứ tự path.
    private var celebrationQueue: [CheckpointCelebration] = []

    @ObservationIgnored
    @Injected(\.getLessonsUseCase) private var getLessonsUseCase

    @ObservationIgnored
    @Injected(\.getWeeklyTargetUseCase) private var getWeeklyTargetUseCase

    @ObservationIgnored
    @Injected(\.getLessonDetailUseCase) private var getLessonDetailUseCase

    @ObservationIgnored
    @Injected(\.featureFlags) private var featureFlags

    init() {
        Task { await loadLessons() }
        Task { await loadWeeklyTarget() }
    }

    /// Tap lesson `current`: fetch detail để đọc `pendingScore`, rồi quyết định
    /// vào màn chấm điểm (đã học xong nhưng chưa chấm) hay flow học mới.
    func resolveLessonEntry(id: String) async -> LessonEntry? {
        guard !isResolvingLesson else { return nil }   // chặn double-tap push 2 lần
        resolveError = nil
        isResolvingLesson = true
        defer { isResolvingLesson = false }
        do {
            let detail = try await getLessonDetailUseCase.execute(.init(id: id, source: .lp))
            if detail.pendingScore {
                if let convId = detail.pendingScoreConversationId {
                    return .resumeScoring(conversationId: convId)
                }
                // Bất thường từ BE: đã học xong nhưng thiếu conversationId → mở như bài mới.
                AppLogger.app.warning("pendingScore=true nhưng pendingScoreConversationId=nil cho lesson \(id) — fallback học mới")
            }
            return .newLesson(id: id)
        } catch {
            AppLogger.app.error("Failed to resolve lesson entry: \(error.localizedDescription)")
            resolveError = error.localizedDescription
            return nil
        }
    }

    func dismissResolveError() {
        resolveError = nil
    }

    func loadLessons() async {
        state = .loading
        do {
            let lessons = try await getLessonsUseCase.execute()
            let items = lessons.map { $0.toLearningPathItem() }
            state = .loaded(items)
            presentCelebrationsIfNeeded(for: items)
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    // MARK: - Checkpoint celebration (Home v2)

    /// Sau khi reload path: nếu có ≥1 checkpoint `justAchieved` (cờ "mới đạt" từ engine BE)
    /// và flag bật → xếp hàng overlay ăn mừng theo thứ tự trên path.
    ///
    /// Client KHÔNG tự lưu "đã xem" / mark-seen — engine BE đảm bảo mỗi checkpoint chỉ phát
    /// tín hiệu "mới đạt" đúng 1 lần (spec §Flow). Không clobber một chuỗi đang chạy dở.
    private func presentCelebrationsIfNeeded(for items: [LearningPathItem]) {
        guard featureFlags.isEnabled(.homeCheckpointCelebration) else { return }
        guard currentCelebration == nil, celebrationQueue.isEmpty else { return }

        let pending: [CheckpointCelebration] = items.compactMap { item in
            guard let checkpoint = item.checkpoint, checkpoint.justAchieved else { return nil }
            return CheckpointCelebration(
                id: item.id,
                number: checkpoint.no ?? 0,
                message: checkpoint.message,
                type: checkpoint.type
            )
        }
        guard !pending.isEmpty else { return }

        // 🔴 TBD PM (AC1 scenario 3): có cap số lần hiện liên tiếp (vd max 3) không?
        // Hiện theo quyết định đã chốt: hiện lần lượt TẤT CẢ theo thứ tự path.
        celebrationQueue = pending
        advanceCelebration()
    }

    /// Đóng overlay hiện tại (tap X hoặc nền dim) → mở mốc kế tiếp nếu còn.
    func dismissCurrentCelebration() {
        advanceCelebration()
    }

    private func advanceCelebration() {
        currentCelebration = celebrationQueue.isEmpty ? nil : celebrationQueue.removeFirst()
    }

    func loadWeeklyTarget() async {
        do {
            weeklyTarget = try await getWeeklyTargetUseCase.execute()
        } catch {
            AppLogger.app.error("Failed to load weekly target: \(error.localizedDescription)")
        }
    }
}

// MARK: - Mapping

private extension Lesson {
    func toLearningPathItem() -> LearningPathItem {
        LearningPathItem(
            id: id,
            title: scenario.title,
            category: context.name,
            subcategory: topic.name,
            state: status.toLearningPathItemState(score: lastScore?.overallScore),
            scoreDetail: lastScore?.toScoreDetail(),
            checkpoint: checkpoint
        )
    }
}

private extension LessonStatus {
    func toLearningPathItemState(score: Int?) -> LearningPathItemState {
        switch self {
        case .completed:
            return .completed(AssessmentLevel(score: score ?? 0))
        case .available:
            return .current
        case .locked, .upcoming:
            return .locked
        }
    }
}

private extension AssessmentLevel {
    init(score: Int) {
        if score >= 80 { self = .good }
        else if score >= 60 { self = .medium }
        else { self = .bad }
    }
}

extension LessonScore {
    func toScoreDetail() -> LessonScoreDetail {
        LessonScoreDetail(
            overallScore: Double(overallScore),
            skills: [
                SkillProgress(name: "Pronunciation",    value: Double(d1Pronunciation), color: Color(hex: "9272F2")),
                SkillProgress(name: "Fluency",          value: Double(d2Fluency),       color: Color(hex: "F46906")),
                SkillProgress(name: "Grammar",          value: Double(d3Grammar),       color: Color(hex: "18CFD6")),
                SkillProgress(name: "Vocabulary",       value: Double(d4Vocabulary),    color: Color(hex: "F66BA7")),
                SkillProgress(name: "Task Completion",  value: Double(d5Task),          color: Color(hex: "42CE0F")),
                SkillProgress(name: "Register",         value: Double(d6Register),      color: Color(hex: "F66BF4")),
            ]
        )
    }
}
