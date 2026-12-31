public struct Amount: Hashable, Comparable, Sendable {
    public static let zero = Amount(validCents: 0)
    /// S/ 10,000,000,000.00, the top of an Amount in a copy and in the database. A sum of huge Amounts would be
    /// wrong with nobody knowing (`copy-file.md`).
    public static let largestStored = Amount(validCents: 1_000_000_000_000)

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
