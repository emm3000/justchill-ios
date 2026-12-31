import CoreDomain

extension Amount {
    /// S/ 10,000,000,000.00. A total past 64 bits would be wrong with nobody knowing.
    private static let largestFileCents: Int64 = 1_000_000_000_000

    init?(fileCents: Int64) {
        guard fileCents <= Amount.largestFileCents, let amount = try? Amount(cents: fileCents) else { return nil }
        self = amount
    }
}
