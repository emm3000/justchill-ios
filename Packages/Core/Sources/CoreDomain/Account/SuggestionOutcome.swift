public enum SuggestionOutcome: Equatable, Sendable {
    case added(Account)
    case alreadyThere
    case cancelled
    case failed
}
