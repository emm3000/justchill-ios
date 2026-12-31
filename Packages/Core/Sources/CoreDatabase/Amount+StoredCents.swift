import CoreDomain

/// Every record writes and reads its Amounts through these, so the app never stores one that it cannot read.
extension Amount {
    init(storedCents: Int64) throws(DomainError) {
        guard storedCents <= Amount.largestStored.cents else { throw DomainError.storageFailure }
        try self.init(cents: storedCents)
    }

    func storedCents() throws(DomainError) -> Int64 {
        guard self <= .largestStored else { throw DomainError.storageFailure }
        return cents
    }
}
