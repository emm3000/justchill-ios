public struct MonthlyLimitChange: Hashable, Sendable {
    public let month: Month
    public let amount: Amount?

    public init(month: Month, amount: Amount?) {
        self.month = month
        self.amount = amount
    }
}

extension [MonthlyLimitChange] {
    public func limit(for month: Month) -> Amount? {
        filter { $0.month <= month }
            .max { $0.month < $1.month }?
            .amount
    }
}
