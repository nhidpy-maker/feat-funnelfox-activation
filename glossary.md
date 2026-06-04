# Glossary

Shared vocabulary so humans and agents use the same words for the same things.
If two people use different words for one concept, pick one here and note the alias.

> App: **Languoso** (internal id **IIP505**). Terms below are harvested from the code.

| Term | Means | Not to be confused with |
|------|-------|-------------------------|
| **Lesson** | One unit of learning content (scenario + missions + vocab/phrases + end quiz). Domain `Lesson` / `LessonDetail`. | *Conversation/Session* (a runtime talk), *Quiz* (the check after the talk). |
| **Conversation** | A backend record linking a user+lesson; created by `POST /conversations`, identified by `conversationId`. Drives the SSE session. | *Lesson* (the content). In the API a session is keyed by the **conversationId**. |
| **Session** | A live run of the speaking conversation, streamed over **SSE** (`POST /learning/session/{conversationId}`). | *Lesson*; *Conversation* (the record the session runs against). |
| **Quiz** | The post-talk check (MCQ / read-aloud / sentence-build), one question at a time under a timer. Passing contributes to the score. | *Score* (the numbers it helps produce). |
| **Score** | Result of a finished session. Two shapes: **`LessonScore`** (integer dims, on roadmap cards) and **`SessionScore`** (float dims + sub-scores, post-session). | The quiz; the dashboard `overallScore`. |
| **Dimension (D1–D6)** | The 6 graded skills: **D1 Pronunciation, D2 Fluency, D3 Grammar, D4 Vocabulary, D5 Task, D6 Register**. | The aggregate **L-Score**. |
| **L-Score** | Overall language score (`LScore`) shown on the dashboard / summary. Sub-scores: V (vocab), P (phrase), M (mission). | A single dimension. |
| **Learning path** | The adaptive ordered sequence of lessons toward a user's target, generated at onboarding (`POST /learning/onboarding`). Re-onboarding bumps `pathVersion`. | A single *Lesson* (a node on the path). |
| **Unlock** | A lesson becoming playable. **Server-driven** via `LessonStatus` (`AVAILABLE`/`UPCOMING`/`LOCKED`/`COMPLETED`) — there is no client unlock store. | — |
| **pendingScore** | A lesson finished (talk + quiz) but not yet scored; the client must call `…/score`. | A LOCKED/UPCOMING lesson (never played). |
| **CEFR level** | Proficiency level `A1–C2` (`A0` appears for current/target). Sets talk duration (A1/A2 300s, B1/B2 420s, C1/C2 600s). | — |
| **Context → Topic → Scenario** | Explore's 3-level taxonomy: **Context** (Work, Travel…) contains **Topics**, which contain **Scenarios** (a practiceable situation with available lessons per CEFR). | A learning-path lesson (linear, not free-choice). |
| **Explore** | The free-choice practice tab; starts lessons with `source=explore` to bypass the path lock. | *Home* (the locked linear path). |
| **Mission** | A speaking objective inside a lesson the user should accomplish during the talk. | *Quiz* question. |
| **Checkpoint** | A milestone bubble on the path (`type`: pathProgress / quality / perDim). | *Mission*. |
| **Learning status** | The user's weekly pace state on the dashboard: **Starter / Active / Behind / Off pace** (`CardType`/`LearningStatus`). | A *Score*. |
| **Mascot** | The 3D GLB character (SceneKit) that narrates/roleplays, with on-device lipsync (CMU dictionary visemes). | — |
| **Placement** | A named spot a paywall is shown (`PaywallPlacement`, e.g. `lesson_home_click`); drives the RevenueCat offering. | The **pro** entitlement (what a purchase grants). |
| **Pro / entitlement** | The RevenueCat entitlement (id `"pro"`) that marks a premium user; unlocks lessons + skips onboarding paywalls. | A *Placement*. |
| **Re-target** | Changing the goal/level after onboarding. Implemented by **re-calling** `POST /learning/onboarding`, not a dedicated endpoint. | First-time onboarding. |
| **Apero SDK** | `AperoServiceKitSwift` (`ApeClient`) — the in-house client all HTTP goes through (`sdk.auth/learning/explore/upload`). | A hand-rolled `APIClient` (none exists; the root CLAUDE.md describing one is stale). |
