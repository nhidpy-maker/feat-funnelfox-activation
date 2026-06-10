-- DATA CONTRACT — HARVEST từ app iOS hiện có (IIP505 / "Languoso"), 2026-06-04.
-- Do PM kiểm soát. Thay đổi qua một PR trong contracts/.
--
-- ⚠️ ĐÂY LÀ APP MOBILE **KHÔNG CÓ SQL DATABASE CỤC BỘ**.
-- Persistence duy nhất ở phía client là iOS Keychain (auth token, src:
-- Data/TokenStorage.swift) và UserDefaults (trạng thái onboarding resume/flow-bucket).
-- Mọi dữ liệu dùng chung nằm ở backend (xem contracts/api/openapi.yaml).
--
-- Nên thay vì các bảng, file này ghi lại các **DOMAIN ENTITY Swift trong bộ nhớ** —
-- các shape dữ liệu mà mọi feature truyền qua lại. Đây là struct/enum nằm dưới
-- IIP505/Domain/Entities/, được tạo từ SDK DTO bởi IIP505/Data/Mappers/*.
-- Chúng được viết dưới đây dưới dạng các khối model trong comment (KHÔNG phải DDL thật). `?` = optional.
-- "from X" = lời gọi Mapper / SDK tạo ra nó. Shape field phía server nằm trong
-- OpenAPI contract; các rename dưới đây là chỗ tên Swift khác với tên API.

-- ════════════════════════════════════════════════════════════════════════════
-- AUTH / USER
-- ════════════════════════════════════════════════════════════════════════════
-- AuthSession (struct)            -- từ AuthMapper ← sdk.auth.login
--   user: User; accessToken: String; refreshToken: String
--
-- User (struct)                   -- từ UserMapper ← sdk.auth.login / sdk.auth.me
--   id, deviceId: String; isActive: Bool; createdAt: Date
--   displayName?, nativeLocale?, targetLanguageId?, currentLevelId?: String
--   age?: Int; onboardingCompletedAt?: Date
--   email?, avatar?, timezone?: String; updatedAt?: Date
--   lwRequired?, weeklyLessonsCompleted?: Int
--   learningPath?: UserLearningPath; onboardingData?: UserOnboardingData
--   -- LƯU Ý: mapper hiện để `age` là nil.
--
-- UserLearningPath (struct)       -- tóm tắt gọn nhúng trong User (từ /auth/me)
--   pace?, target?: String; lwRequired?, totalLessonsToTarget?: Int
--
-- UserOnboardingData (struct)     -- các câu trả lời onboarding nhúng trong User
--   currentCEFR?, targetCEFR?, specificTarget?, l1Language?: String
--   topics: [String]; deadlineWeeks?: Int

-- ════════════════════════════════════════════════════════════════════════════
-- ONBOARDING / LEARNING PATH
-- ════════════════════════════════════════════════════════════════════════════
-- OnboardingSubmission (struct)   -- request → OnboardingMapper.toSDKRequest (gửi đi)
--   userName?: String; age?: Int; currentCEFR: CEFRLevel; targetCEFR?: CEFRLevel
--   specificTarget?: String; topics?: [String]; deadlineWeeks?, studyDaysPerWeek?, lessonsPerWeek?: Int
--   persona?, accent?, feedbackStyle?: String; l1Language: String; targetLanguage: String
--
-- LearningPath (struct)           -- từ OnboardingMapper ← sdk.learning.onboarding
--   user: LearningPathUser; totalLessonsToTarget, totalLessonsJourney, lwRequired, lessonsPerDay: Int
--   selectedContexts: [String]; pace: String; levelDistribution: [String:Int]
--   lessons: [LearningPathLesson]; checkpoints: [LearningPathCheckpoint]; first3Details: [LearningPathLessonDetail]
--
-- LearningPathUser (struct)
--   name?: String; currentCefr: String; targetCefr?, goal?, deadline?: String
--   deadlineWeeks?: Int; l1Language, targetLanguage: String; studyDaysPerWeek?: Int; lwRequired: Int
--
-- LearningPathLesson (struct)     -- một entry roadmap đã lên kế hoạch
--   order: Int; lessonRef, lessonId, level: String; phase?, context?, topic?, scenarioTitle?, backgroundScenario?: String
--
-- LearningPathCheckpoint (struct) -- atLesson: Int; type, message: String
--
-- LearningPathLessonDetail (struct) -- chi tiết prefetch cho 3 lesson đầu tiên
--   order: Int; lessonRef: String; setup?: String; level: String
--   scenarioTitle?, scenarioDescription?: String; timeTalk?, timeQuiz?: Int
--   contextName?, topicName?, introLesson?: String
--   missions: [LearningPathMission]; vocabularies: [LearningPathVocabulary]; phrases: [LearningPathPhrase]
-- LearningPathMission (struct)      missionRef, title: String; intro?: String; order: Int
-- LearningPathVocabulary (struct)   vocabRef, vocabularyDisplay: String; wordType?, definitionTarget?, phonetic?, definitionNative?, vocabAudioUrl?: String
-- LearningPathPhrase (struct)       phraseRef, text: String; meaningTarget?, meaningNative?, context?, phraseAudio?: String

-- ════════════════════════════════════════════════════════════════════════════
-- LESSONS / LESSON DETAIL
-- ════════════════════════════════════════════════════════════════════════════
-- Lesson (struct)                 -- item trong danh sách roadmap, từ LessonMapper ← sdk.learning.listLessons
--   id, lessonRef: String; status: LessonStatus
--   unlockedAt?, completedAt?: Date; lastScore?: LessonScore
--   missions: [LessonMission]; scenario: LessonScenario; context: LessonContext; topic: LessonTopic; checkpoint?: LessonCheckpoint
--
-- LessonStatus (enum:String)      available="AVAILABLE" | locked="LOCKED" | completed="COMPLETED" | upcoming="UPCOMING"
-- LessonCheckpointType (enum:String) quality | perDim | pathProgress
-- LessonCheckpoint (struct)       type: LessonCheckpointType; message: String; no?: Int; justAchieved: Bool
--                                   (no → hiển "CHECKPOINT 0X"; justAchieved → engine LP set true ĐÚNG 1 LẦN
--                                    cho overlay ăn mừng Home v2, client KHÔNG dedup/mark-seen — xem user_checkpoint §D.2)
-- LessonMission (struct)          id, title: String; intro?, introAudioUrl?: String; order: Int
-- LessonScenario (struct)         id, title: String; description?, backgroundImageUrl?: String  (SDK backgroundImg → đổi tên thành backgroundImageUrl)
-- LessonContext (struct)          id, name: String
-- LessonTopic (struct)            id, name: String
-- LessonScore (struct)            -- tóm tắt điểm gần nhất trên một item danh sách; các chiều kiểu INTEGER
--   overallScore, d1Pronunciation, d2Fluency, d3Grammar, d4Vocabulary, d5Task, d6Register: Int; topTip?: String
--
-- LessonDetail (struct)           -- từ LessonMapper ← sdk.learning.lessonDetail
--   id, lessonRef: String; intro?, introAudioUrl?: String; timeTalk?, timeQuiz?: Int
--   scenario: LessonScenario; level: CEFRLevel
--   missions: [LessonMission]; vocabulary: [LessonVocabulary]; phrases: [LessonPhrase]; questions: [LessonQuestion]
--   pendingScore: Bool; pendingScoreConversationId?: String
-- LessonVocabulary (struct)       id, display: String; wordType?, definition?, definitionNative?, phonetic?, audioUrl?: String; order: Int
-- LessonPhrase (struct)           id, text: String; meaningTarget?, meaningNative?, audioUrl?: String; order: Int
--
-- CEFRLevel (enum:String, CaseIterable)  a1="A1" a2 b1 b2 c1 c2="C2"
--   + giá trị computed talkDurationInSec: A1/A2=300, B1/B2=420, C1/C2=600

-- ════════════════════════════════════════════════════════════════════════════
-- QUIZ
-- ════════════════════════════════════════════════════════════════════════════
-- LessonQuestionType (enum:String)  mcq="MCQ" | readAloud="READ_ALOUD" | sentenceBuild="SENTENCE_BUILD"
-- LessonQuizPayload (enum + assoc)  mcq(options:[String], correctIndex:Int) | readAloud(promptDisplay:String) | sentenceBuild(wordsGiven:[String], examples:[String])
-- LessonQuestion (struct)         id: String; type: LessonQuestionType; order: Int; prompt?: String; quizTime?: Int; payload: LessonQuizPayload
-- QuizAnswer (enum + assoc)       mcq(index:Int) | readAloud(text:String) | sentenceBuild(sentence:String)
-- QuizEvaluation (struct)         quizId: String; quizType: LessonQuestionType; score: Double(0.0/0.5/1.0); feedback?: String
--                                 quizCompleted, quizTotal: Int; allQuizCompleted: Bool
-- QuizEvaluationError (enum:Error)  alreadyAnswered   (HTTP 409/ERR111 → client tự chấm điểm cục bộ)

-- ════════════════════════════════════════════════════════════════════════════
-- SPEAKING SESSION
-- ════════════════════════════════════════════════════════════════════════════
-- SessionScore (struct)           -- điểm AI đầy đủ, từ SpeakingSessionMapper ← sdk.learning.scoreLesson; các chiều kiểu FLOAT
--   lessonId: String; overallScore(LScore), vScore, pScore, mScore: Double
--   d1Pronunciation..d6Register: Double; subDims: [String:[String:Double]]
--   vocab/phrase/mission Completed+Total: Int; topMistakesTotal: Int
--   vocabScores, phraseScores, missionScores: [String:Double]
--   weakestDim?, weakestSubDim?, topTip?: String; summary: [String]
--   topMistakes: [SessionScoreMistake]; lessonInfo?: SessionScoreLessonInfo; nextLesson?: SessionScoreNextLesson
-- SessionScoreMistake (struct)    wrong, correct: String
-- SessionScoreLessonInfo (struct) scenarioTitle?, contextName?, topicName?, level?: String
-- SessionScoreNextLesson (struct) lessonId?, scenarioTitle?, contextName?, topicName?, level?: String
--
-- SpeakingSessionEvent (enum + assoc)  -- map từ các stream event của SDK
--   textChunk(String) | turnComplete(botText:String?, hint:String?, missionMoment:Bool, completedMissions:[String])
--   | ttsReady(URL) | ttsUnavailable | sessionFinished(quizIds:[String]) | error(String)
--
-- SpeakingTranscript (struct)     text: String; isFinal: Bool          -- chunk STT on-device
-- RecordingOutput (struct)        audioFileUrl?: URL; transcript: String
-- SpeakingSessionResult (struct)  sessionId: String; recordingOutputs: [RecordingOutput]; fullTranscript: String; durationSeconds: Int; completedAt: Date
-- ConversationSource (enum)       lp | explore   -- gửi dưới dạng `source` trong POST /conversations + query lesson-detail
--
-- SpeakingScore (struct) — LEGACY/KHÔNG DÙNG (4 chiều; đã bị SessionScore thay thế; không mapper nào tham chiếu)

-- ════════════════════════════════════════════════════════════════════════════
-- EXPLORE  (ExploreContext* = model API thật; ContextConversation* = chỉ là mẫu/preview)
-- ════════════════════════════════════════════════════════════════════════════
-- ExploreContext (struct)         id, slug, name: String; order, topicCount, progressPercent: Int; thumbnailUrl?: String
-- ExploreTopic (struct)           id, slug, name: String; order, progressPercent: Int; scenarios: [ExploreScenario]
-- ExploreScenario (struct)        id, title: String; description?, backgroundImg?: String
--                                 completedCount, totalCount, progressPercent: Int; state: ExploreScenarioState; availableLessons: [ExploreAvailableLesson]
-- ExploreAvailableLesson (struct) lessonId: String; cefr: CEFRLevel; cefrOrder: Int; done, recommended: Bool
-- ExploreScenarioState (enum:String) start | resume | startOver
-- ContextConversation / ConversationTopic / ConversationScenario  -- model mẫu-preview (không có SDK mapper); Explore VM map API thật vào đây cho UI card cũ

-- ════════════════════════════════════════════════════════════════════════════
-- DASHBOARD / REPORT  (+ gamification: weekly target)
-- ════════════════════════════════════════════════════════════════════════════
-- Dashboard (struct)              -- từ DashboardMapper ← sdk.learning.dashboard
--   status: LearningStatus; qualityScore: [DashboardQualityScoreEntry]; learningTime: DashboardLearningTime; overallScore?: DashboardOverallScore
-- LearningStatus (enum)           starter | active | behind | offPace
-- DashboardPeriod (enum:String)   week | month
-- DashboardQualityScoreEntry      date: String("YYYY-MM-DD"); avgScore?: Double (nil = ngày đó không có lesson)
-- DashboardLearningTimeEntry      label: String; date?: String; durationMinutes: Int
-- DashboardLearningTime           period: DashboardPeriod; entries: [..]; totalMinutes: Int; avgMinutes?: Int
-- DashboardOverallScore           lScore: Double; dims: [String:Double]; weakestDim?, strongestDim?: String
--                                 trend?: [String:String]; lastOverallFeedback?: String; lastUpdatedAt?: Date
-- WeeklyTarget (struct)           goal: String; targetPerWeek, completedThisWeek: Int   -- DẪN XUẤT từ User bởi UserMapper.toWeeklyTarget
-- LearningCard / CardType (enum:String) starter="Starter" active behind offPace="OffPace"  -- biến thể UI của card home (trong app, phản chiếu LearningStatus)

-- ════════════════════════════════════════════════════════════════════════════
-- MONETIZATION
-- ════════════════════════════════════════════════════════════════════════════
-- PaywallPlacement (enum:String)  onboardingPaywall201="onboarding_paywall_201" | onboardingPaywall202 |
--                                 settings | lessonHomeClick="lesson_home_click" | lessonExploreClick |
--                                 bannerReportClick | retargetReportClick
--   -- quyết định offering RevenueCat được hiển thị; entitlement id = "pro". Không có DTO (native của RevenueCat).
--   -- (BA logic `Monetization/paywall-placement.md` map P1..P7; P7 = home_discount_popup chưa có trong enum code.)

-- ████████████████████████████████████████████████████████████████████████████
-- PROPOSED BACKEND — thu từ BA logic docs (`/private/tmp/languoso-logic-docs`), 2026-06-04
-- ⚠️ DESIGN INTENT, CHƯA HIỆN THỰC: các shape dưới đây là engine BE/AI mà tài liệu nghiệp vụ
-- đề xuất — KHÔNG có trong iOS client (client không có DB cục bộ; nó đọc các shape này gián tiếp
-- qua learningPath/dashboard/score response). Để riêng dưới đây để PM curate; đừng nhầm với domain
-- entity iOS ở trên. Nhiều phần còn draft / có 2 phiên bản (xem decisions/0004-learning-engine-logic.md).
-- ████████████████████████████████████████████████████████████████████████████

-- ──────────── Learning Path persistence (DDL gốc từ logic-update-lp-checkpoint-v2.md §D.2) ────────────
ALTER TABLE user_progress ADD COLUMN dim_avg DECIMAL(3,2);   -- mean(D1..D6) cho UI + Quality/Level Check

CREATE TABLE user_wins (              -- 61 achievement "wins" (Quality/Per-Dim/Streak/Path/Halfway/Mastered)
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL,
    win_id VARCHAR(30) NOT NULL,      -- vd 'solid', 'b1_mastered', 'pronunciation_b1_star', 'streak_10'
    earned_at TIMESTAMPTZ DEFAULT NOW(),
    shown_inline BOOLEAN DEFAULT TRUE,
    metadata JSONB,
    UNIQUE(user_id, win_id)           -- trao 1 lần/win
);

CREATE TABLE level_check_history (    -- kết quả mỗi lần check PASS LEVEL 1 CEFR subset
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL,
    cefr VARCHAR(2) NOT NULL,
    result VARCHAR(20) NOT NULL,      -- mastered | remedial_round | not_mastered
    L_avg DECIMAL(4,1),
    dim_avg DECIMAL(3,2),
    remedial_round_number SMALLINT DEFAULT 0,
    checked_at TIMESTAMPTZ DEFAULT NOW()
);

-- ──────────── Streak V2 (từ streak-v2-logic.md) ────────────
-- user_streak           user_id, current_streak:int, longest_streak:int,
--                       last_activity_date:date(UTC), updated_at:timestamp
-- user_activity_log     user_id, activity_date:date(LOCAL — convert từ UTC + timezone_offset),
--                       lesson_id, completed_at:timestamp(UTC), timezone_offset:string("+07:00")
--   -- activity_date (local) là trường dùng render calendar + check streak; KHÔNG dùng completed_at raw.

-- ──────────── Badge V1 record (từ badge-v1-logic.md) ────────────
-- badge_record          badge_id:string(B01..B12), user_id, earned_at:timestamp, trigger_lesson_id?:string
--   -- lưu theo account; không hidden badge; 12 badge cố định (xem features/gamification/spec.md).

-- ──────────── LP engine JSON state (interface, BE tự quyết DDL chi tiết — tong-hop-lp-ver1.md §6) ───────
-- roadmap_meta          user_id; total_lessons:int(=30 ở OB); roadmap_summary; pace_feasibility(comfortable|tight|aggressive);
--                       target_cefr_path; duration_weeks, lessons_per_week, study_days_per_week:int;
--                       estimated_completion_date:date; version:int
-- path_item             user_id; lesson_no:int; lesson_id?(null nếu Mode B); composition_mode(pick_as_is|assemble);
--                       source_elements?:[{type(vocab|phrase|mission|scenario), element_id}];
--                       status(upcoming|current|passed|failed_extra_1|failed_extra_2); l_score?:int;
--                       is_extra:bool; parent_lesson_no?:int; completed_at?
-- user_checkpoint       user_id; cp_no:int(1..4); trigger_after_lesson_no:int; target_dim(D1..D6|overall);
--                       target_score:int(0-100); cp_name(≤40 char); skill_label(BE-derived); skill_detail(LLM);
--                       level_label(≤8 char, chứa CEFR token); status(pending|achieved — KHÔNG hiển UI);
--                       actual_at_check?, checked_at?
-- user_lpw_history      user_id; week_no:int; lessons_per_week, prev_lessons_per_week, delta:int;
--                       velocity_ratio:float; avg_l_score:int; needed_lpw_to_finish:int;
--                       alignment(behind|on_track|ahead); projected_completion_date:date;
--                       change_reason(init|weekly_review_push|weekly_review_reduce|weekly_review_keep|user_manual|retarget_reset)
-- pool_coverage         user_id; computed_at; trigger(init|rebuild); specific_target_raw; current_cefr, target_cefr;
--                       pool_coverage_pct:int; n_high/medium/low_match:int; gap_summary(≤200); missing_topics_hint:[≤5];
--                       action_taken(blocked_modal|banner_warning|silent_log|silent)
-- user_retarget_events  user_id; triggered_at; days_inactive:int; modal_action(keep|retarget|dismiss); resolved_at?; next_check_at?

-- ──────────── Lesson runtime session state (⚠️ CHỈ tồn tại ở v5 — bản v6 KHÔNG lưu mid-lesson) ──────────
-- session (v5)          lesson_id; status(IN_PROGRESS|...); sub_status(TALK_ACTIVE|TALK_PENDING|TALK_DONE|
--                       QUIZ_ACTIVE|QUIZ_PENDING|QUIZ_DONE|SCORING); created_at, pending_since?, last_saved_at;
--                       talk_data{ conversation_history[], timer_remaining_sec, tracking{vocab_detected[],
--                       phrases_detected[], missions_status{}} }; quiz_data?{ quizzes[], answers{}, current_index }
--   -- v6: chỉ persist khi COMPLETED (scores + dims + vocab/phrase results + transcript). Xem features/lesson/spec.md.
