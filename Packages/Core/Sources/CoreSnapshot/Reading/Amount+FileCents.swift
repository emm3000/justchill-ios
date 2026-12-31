import CoreDomain

extension Amount {
    /// S/ 10,000,000,000.00. The app adds Amounts, and it would stop at a sum that does not fit in 64 bits.
    private static let largestFileCents: Int64 = 1_000_000_000_000

    init?(fileCents: Int64) {
        guard fileCents <= Amount.largestFileCents, let amount = try? Amount(cents: fileCents) else { return nil }
        self = amount
    }
}
