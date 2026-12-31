/// A row of "En qué se fue".
public struct CategorySpending: Equatable, Sendable {
    /// Nil for the Uncategorized Spends and for those of a deleted Category.
    public let category: Category?
    public let spend: Amount
    /// Of the Spends of the Month. Zero is less than one in a hundred.
    public let percentage: Int
}

extension [CategorySpending] {
    /// One row for each Category of `spends`, the largest first.
    init(of spends: [ListedMovement]) {
        let rows = Dictionary(grouping: spends, by: \.category)
            .map { category, listed in (category: category, spend: listed.map(\.movement).total(of: .spend)) }
            .sorted { first, second in
                if first.spend != second.spend {
                    return first.spend > second.spend
                }
                return Category.isNamedBefore(first.category, second.category)
            }
        self = zip(rows, rows.map(\.spend).percentages).map { row, percentage in
            CategorySpending(category: row.category, spend: row.spend, percentage: percentage)
        }
    }
}

extension Category {
    /// By name as in the pad, then by id. Nil is the row of the Uncategorized Spends.
    fileprivate static func isNamedBefore(_ first: Category?, _ second: Category?) -> Bool {
        String.isListedBefore(
            (first?.name ?? [Category].reservedName, first?.id.rawValue ?? ""),
            (second?.name ?? [Category].reservedName, second?.id.rawValue ?? ""))
    }
}
