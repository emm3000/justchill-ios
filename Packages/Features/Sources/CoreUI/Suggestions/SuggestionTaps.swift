import CoreDomain

/// What came of the taps on the suggested Accounts, wherever they are offered. The same one is never added twice.
/// `docs/product/accounts.md`, "Adding one".
public struct SuggestionTaps {
    /// Something was not added, which stays said until the next tap.
    public private(set) var hasFailed = false
    private var running: Set<SuggestedAccount> = []
    private var added: Set<SuggestedAccount> = []

    public init() {}

    public var isAdding: Bool {
        !running.isEmpty
    }

    /// The ones being added and the ones that were.
    public var tapped: Set<SuggestedAccount> {
        running.union(added)
    }

    /// False when it was already tapped, and there is nothing to add.
    public mutating func start(_ suggestion: SuggestedAccount) -> Bool {
        guard !tapped.contains(suggestion) else { return false }
        hasFailed = false
        running.insert(suggestion)
        return true
    }

    /// Another one that ends well leaves the failure said.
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

    /// They become Accounts like any other.
    public mutating func forgetAdded() {
        added = []
    }
}
