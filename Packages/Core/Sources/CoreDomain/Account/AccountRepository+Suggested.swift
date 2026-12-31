/// What came of a tap on a suggestion.
public enum SuggestionOutcome: Equatable, Sendable {
    case added(Account)
    /// Its name was taken meanwhile, so there is nothing to add and nothing to say.
    case alreadyThere
    /// The screen left. That is not a failure.
    case cancelled
    case failed
}

extension AccountRepository {
    public func add(_ suggestion: SuggestedAccount) async -> SuggestionOutcome {
        do {
            return .added(try await add(name: suggestion.name, type: suggestion.type))
        } catch .accountNameTaken {
            return .alreadyThere
        } catch {
            return Task.isCancelled ? .cancelled : .failed
        }
    }
}
