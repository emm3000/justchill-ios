import CoreDomain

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
