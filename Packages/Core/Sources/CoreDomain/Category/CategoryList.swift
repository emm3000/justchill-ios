public struct CategoryList: Hashable, Sendable {
    public let categories: [CountedCategory]
    public let uncategorizedSpends: Int

    public init(categories: [CountedCategory], uncategorizedSpends: Int) {
        self.categories = categories
        self.uncategorizedSpends = uncategorizedSpends
    }
}
