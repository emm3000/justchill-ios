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
