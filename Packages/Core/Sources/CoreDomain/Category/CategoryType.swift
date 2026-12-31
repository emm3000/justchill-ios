public enum CategoryType: String, CaseIterable, Hashable, Sendable {
    case income = "Income"
    case spend = "Spend"
}

extension CategoryType {
    public init(for movementType: MovementType) {
        switch movementType {
        case .income: self = .income
        case .spend: self = .spend
        }
    }
}
