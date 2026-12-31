import CoreDomain

extension Amount {
    /// The top of every stored Amount: the largest one a copy brings (`copy-file.md`), doubled by the largest
    /// Interest the app takes. Only a damaged database holds more, and its totals would be wrong in silence.
    private static let largestStoredCents: Int64 = 2_000_000_000_000

    init(storedCents: Int64) throws(DomainError) {
        guard storedCents <= Amount.largestStoredCents else { throw DomainError.storageFailure }
        try self.init(cents: storedCents)
    }
}
