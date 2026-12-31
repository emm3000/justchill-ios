/// A row of Categorías: a Category and how many live Movements it has, of every Month.
public struct CountedCategory: Hashable, Sendable {
    public let category: Category
    public let movements: Int

    public init(category: Category, movements: Int) {
        self.category = category
        self.movements = movements
    }
}

extension [CountedCategory] {
    /// Most Movements first. It is not the order of the pad.
    public func inListOrder() -> [CountedCategory] {
        sorted { first, second in
            if first.movements != second.movements {
                return first.movements > second.movements
            }
            return String.isListedBefore(
                (first.category.name, first.category.id.rawValue),
                (second.category.name, second.category.id.rawValue))
        }
    }
}
