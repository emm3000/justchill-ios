public struct CategorySpending: Equatable, Sendable {
    public let category: Category?
    public let spend: Amount
    public let percentage: Int
}

extension [CategorySpending] {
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
    fileprivate static func isNamedBefore(_ first: Category?, _ second: Category?) -> Bool {
        String.isListedBefore(
            (first?.name ?? [Category].reservedName, first?.id.rawValue ?? ""),
            (second?.name ?? [Category].reservedName, second?.id.rawValue ?? ""))
    }
}
