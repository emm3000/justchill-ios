public enum CategoryType: String, CaseIterable, Hashable, Sendable {
    case income = "Income"
    case spend = "Spend"
}

extension CategoryType {
    /// The type of the Categories that a Movement of `movementType` can carry.
    public init(for movementType: MovementType) {
        switch movementType {
        case .income: self = .income
        case .spend: self = .spend
        }
    }
}
