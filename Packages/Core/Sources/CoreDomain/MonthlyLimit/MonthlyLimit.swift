public struct MonthlyLimit: Hashable, Sendable {
    private static let settableCents: ClosedRange<Int64> = 100...999_999_900

    public let amount: Amount

    public init?(_ amount: Amount) {
        guard MonthlyLimit.settableCents.contains(amount.cents) else { return nil }
        guard amount.cents.isMultiple(of: Amount.centsPerSol) else { return nil }
        self.amount = amount
    }

    public init?(cuttingCentsOf stored: Amount) {
        self.init(Amount(validCents: stored.cents - stored.cents % Amount.centsPerSol))
    }
}
