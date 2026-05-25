import Foundation

struct FinalizeFlowConfig: Codable, Equatable {
    let flows: [ScreenEntry]

    var summarySpec: SummarySpec? {
        for entry in flows {
            if case .summary(let s) = entry.spec { return s }
        }
        return nil
    }

    var loadingSpec: LoadingSpec? {
        for entry in flows {
            if case .loading(let s) = entry.spec { return s }
        }
        return nil
    }

    var summaryScreenId: String {
        for entry in flows {
            if case .summary = entry.spec { return entry.id }
        }
        return "Summarized"
    }

    var loadingScreenId: String {
        for entry in flows {
            if case .loading = entry.spec { return entry.id }
        }
        return "Loading"
    }

    var learningPathScreenId: String {
        for entry in flows {
            if case .learningPath = entry.spec { return entry.id }
        }
        return "Learning Path"
    }
}
