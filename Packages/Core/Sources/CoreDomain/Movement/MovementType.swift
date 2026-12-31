public enum MovementType: String, CaseIterable, Hashable, Sendable {
    case income = "Income"
    case spend = "Spend"
}

extension MovementType {
    /// The type of a Movement that carries a Category of `categoryType`.
    public init(for categoryType: CategoryType) {
        switch categoryType {
        case .income: self = .income
        case .spend: self = .spend
        }
    }
}
