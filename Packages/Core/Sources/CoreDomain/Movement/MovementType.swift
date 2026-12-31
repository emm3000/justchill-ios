public enum MovementType: String, CaseIterable, Hashable, Sendable {
    case income = "Income"
    case spend = "Spend"
}

extension MovementType {
    public init(for categoryType: CategoryType) {
        switch categoryType {
        case .income: self = .income
        case .spend: self = .spend
        }
    }
}
