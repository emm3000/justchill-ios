/// What came of a tap on a suggestion.
public enum SuggestionOutcome: Equatable, Sendable {
    case added(Account)
    /// Its name was taken meanwhile, so there is nothing to add and nothing to say.
    case alreadyThere
    /// The screen left. That is not a failure.
    case cancelled
    case failed
}
