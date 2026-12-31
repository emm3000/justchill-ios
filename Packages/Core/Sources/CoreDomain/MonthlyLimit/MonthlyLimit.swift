/// A limit a person can set: whole soles, from S/ 1 to S/ 9,999,999.
public struct MonthlyLimit: Hashable, Sendable {
    private static let settableCents: ClosedRange<Int64> = 100...999_999_900

    public let amount: Amount

    public init?(_ amount: Amount) {
        guard MonthlyLimit.settableCents.contains(amount.cents) else { return nil }
        guard amount.cents.isMultiple(of: Amount.centsPerSol) else { return nil }
        self.amount = amount
    }

    /// A stored limit without its cents, which only a copy can bring. Nil when what is left cannot be set.
    public init?(cuttingCentsOf stored: Amount) {
        self.init(Amount(validCents: stored.cents - stored.cents % Amount.centsPerSol))
    }
}
