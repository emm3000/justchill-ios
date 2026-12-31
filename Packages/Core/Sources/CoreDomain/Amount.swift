public struct Amount: Hashable, Comparable, Sendable {
    public static let zero = Amount(validCents: 0)

    public static let centsPerSol: Int64 = 100

    public let cents: Int64

    public init(cents: Int64) throws(DomainError) {
        guard cents >= 0 else { throw DomainError.negativeAmount(cents: cents) }
        self.cents = cents
    }

    init(validCents: Int64) {
        cents = validCents
    }

    /// A sum that does not fit in 64 bits stays at the largest Amount. Only a damaged ledger gets there.
    public static func + (lhs: Amount, rhs: Amount) -> Amount {
        let (sum, overflows) = lhs.cents.addingReportingOverflow(rhs.cents)
        return Amount(validCents: overflows ? .max : sum)
    }

    public static func < (lhs: Amount, rhs: Amount) -> Bool {
        lhs.cents < rhs.cents
    }
}
