/// A limit a person can set: whole soles, from S/ 1 to S/ 9,999,999.
public struct MonthlyLimit: Hashable, Sendable {
    private static let settableCents: ClosedRange<Int64> = 100...999_999_900
    private static let centsInSol: Int64 = 100

    public let amount: Amount

    public init?(_ amount: Amount) {
        guard MonthlyLimit.settableCents.contains(amount.cents) else { return nil }
        guard amount.cents.isMultiple(of: MonthlyLimit.centsInSol) else { return nil }
        self.amount = amount
    }
}
