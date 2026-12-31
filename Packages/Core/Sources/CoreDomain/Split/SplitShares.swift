public struct SplitShares: Hashable, Sendable {
    public let others: [Share]
    public let own: Amount
    public let excess: Amount?

    public init(of amount: Amount, among people: [SplitPerson]) {
        let changed = people.compactMap(\.changedShare)
        let unchanged = amount.minus(changed.reduce(.zero, +)) ?? .zero
        let equalCount = people.count - changed.count + 1
        let equalShare = Amount(validCents: unchanged.cents / Int64(equalCount))
        others = people.map { Share(person: $0.person, amount: $0.changedShare ?? equalShare) }

        let owed = others.map(\.amount).reduce(.zero, +)
        own = amount.minus(owed) ?? .zero
        excess = owed > amount ? owed.minus(amount) : nil
    }
}

extension Amount {
    fileprivate func minus(_ other: Amount) -> Amount? {
        other <= self ? Amount(validCents: cents - other.cents) : nil
    }
}
