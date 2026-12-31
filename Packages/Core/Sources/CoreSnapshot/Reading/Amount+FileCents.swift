import CoreDomain

extension Amount {
    init?(fileCents: Int64) {
        guard fileCents <= Amount.largestStored.cents, let amount = try? Amount(cents: fileCents) else { return nil }
        self = amount
    }
}
