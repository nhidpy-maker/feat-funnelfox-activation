import Foundation

extension OnboardingUserProfile {

    func makeSubmission(
        defaultL1Language: String = "vi",
        defaultTargetLanguage: String = "en"
    ) -> OnboardingSubmission {
        OnboardingSubmission(
            currentCEFR: cefr(for: "current_level") ?? .a1,
            l1Language: singleString(for: "mother_tongue") ?? defaultL1Language,
            targetLanguage: singleString(for: "learning_language") ?? defaultTargetLanguage,
            userName: trimmedText(for: "user_name"),
            age: ageMidpoint(for: "age_range"),
            targetCEFR: cefr(for: "target_level"),
            specificTarget: trimmedText(for: "learning_goal"),
            topics: multi(for: "topics"),
            deadlineWeeks: deadlineWeeks(for: "goal_timeline"),
            studyDaysPerWeek: nil,
            lessonsPerWeek: nil,
            persona: singleString(for: "ai_attitude"),
            accent: nil,
            feedbackStyle: singleString(for: "feedback_style")
        )
    }

    private func trimmedText(for key: String) -> String? {
        guard case .text(let raw)? = answer(for: key) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func singleString(for key: String) -> String? {
        guard case .single(let value)? = answer(for: key) else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func multi(for key: String) -> [String]? {
        switch answer(for: key) {
        case .multi(let values): return values.isEmpty ? nil : values
        case .single(let v):     return [v]
        default:                 return nil
        }
    }

    private func cefr(for key: String) -> CEFRLevel? {
        guard let raw = singleString(for: key) else { return nil }
        return CEFRLevel(loose: raw)
    }

    private func ageMidpoint(for key: String) -> Int? {
        guard let raw = singleString(for: key) else { return nil }
        // Buckets in onboarding-default.json: under_18, 18_24, 25_34, 35_44, 45_54, 55_plus.
        switch raw {
        case "under_18": return 16
        case "55_plus":  return 60
        default:
            let parts = raw.split(separator: "_").compactMap { Int($0) }
            guard parts.count == 2 else { return nil }
            return (parts[0] + parts[1]) / 2
        }
    }

    private func deadlineWeeks(for key: String) -> Int? {
        guard let raw = singleString(for: key) else { return nil }
        // "Help me decide" → sentinel 999 so the backend can recognise
        // "user explicitly opted out of a deadline" instead of treating
        // it as a missing answer.
        if raw == "help" { return 999 }
        // Buckets: 1_month, 3_months, 6_months, 1_year (and possibly variants).
        let parts = raw.split(separator: "_")
        guard parts.count == 2, let n = Int(parts[0]) else { return nil }
        switch parts[1] {
        case "week", "weeks":   return n
        case "month", "months": return n * 4
        case "year", "years":   return n * 52
        default:                return -1
        }
    }
}
