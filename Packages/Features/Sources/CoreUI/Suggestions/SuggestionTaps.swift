import CoreDomain

public struct SuggestionTaps {
    public private(set) var hasFailed = false
    private var running: Set<SuggestedAccount> = []
    private var added: Set<SuggestedAccount> = []

    public init() {}

    public var isAdding: Bool {
        !running.isEmpty
    }

    public var tapped: Set<SuggestedAccount> {
        running.union(added)
    }

    public mutating func start(_ suggestion: SuggestedAccount) -> Bool {
        guard !tapped.contains(suggestion) else { return false }
        hasFailed = false
        running.insert(suggestion)
        return true
    }

    public mutating func finish(_ suggestion: SuggestedAccount, as outcome: SuggestionOutcome) {
        running.remove(suggestion)
        switch outcome {
        case .added: added.insert(suggestion)
        case .alreadyThere, .cancelled: break
        case .failed: hasFailed = true
        }
    }

    public mutating func forgetFailure() {
        hasFailed = false
    }

    public mutating func forgetAdded() {
        added = []
    }
}
