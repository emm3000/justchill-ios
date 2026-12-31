/// From this Month on, the limit is this. No Amount means it was removed.
public struct MonthlyLimitChange: Hashable, Sendable {
    public let month: Month
    public let amount: Amount?

    public init(month: Month, amount: Amount?) {
        self.month = month
        self.amount = amount
    }
}

extension [MonthlyLimitChange] {
    /// The limit a Month has: the one of the latest change that is not after it.
    public func limit(for month: Month) -> Amount? {
        filter { $0.month <= month }
            .max { $0.month < $1.month }?
            .amount
    }
}
