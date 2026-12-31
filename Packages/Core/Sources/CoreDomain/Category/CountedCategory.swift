import Foundation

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
            let names = first.category.name.compare(
                second.category.name, options: [.caseInsensitive, .diacriticInsensitive])
            if names != .orderedSame {
                return names == .orderedAscending
            }
            return first.category.id.rawValue < second.category.id.rawValue
        }
    }
}
