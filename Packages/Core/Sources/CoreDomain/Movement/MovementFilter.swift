/// What a Movement has to pass to be found. What is empty lets everything pass. `docs/product/search.md`, "The rules".
public struct MovementFilter: Hashable, Sendable {
    public let word: FilterWord?
    /// A Movement passes with any of them.
    public let categoryIDs: Set<CategoryID>
    public let amounts: AmountRange?

    public init(word: FilterWord? = nil, categoryIDs: Set<CategoryID> = [], amounts: AmountRange? = nil) {
        self.word = word
        self.categoryIDs = categoryIDs
        self.amounts = amounts
    }

    public var isEmpty: Bool {
        word == nil && categoryIDs.isEmpty && amounts == nil
    }

    /// A chosen Category that was deleted leaves the filter.
    func keeping(_ liveCategories: [Category]) -> MovementFilter {
        MovementFilter(
            word: word, categoryIDs: categoryIDs.intersection(liveCategories.map(\.id)), amounts: amounts)
    }

    func lets(_ listed: ListedMovement) -> Bool {
        // The word goes last because looking in a text is what takes time.
        passesCategories(listed) && passesAmounts(listed) && passesWord(listed)
    }

    private func passesCategories(_ listed: ListedMovement) -> Bool {
        guard !categoryIDs.isEmpty else { return true }
        guard let category = listed.category else { return false }
        return categoryIDs.contains(category.id)
    }

    private func passesAmounts(_ listed: ListedMovement) -> Bool {
        amounts?.contains(listed.movement.amount) ?? true
    }

    private func passesWord(_ listed: ListedMovement) -> Bool {
        guard let word else { return true }
        return word.amount == listed.movement.amount
            || word.isContained(in: listed.movement.description)
            || listed.category.map { word.isContained(in: $0.name) } ?? false
    }
}
