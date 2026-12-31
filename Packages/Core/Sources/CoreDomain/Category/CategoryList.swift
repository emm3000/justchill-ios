/// What Categorías lists.
public struct CategoryList: Hashable, Sendable {
    /// Both types, in the order of the list.
    public let categories: [CountedCategory]
    /// The live Spends with no Category, or with a deleted one.
    public let uncategorizedSpends: Int

    public init(categories: [CountedCategory], uncategorizedSpends: Int) {
        self.categories = categories
        self.uncategorizedSpends = uncategorizedSpends
    }
}
