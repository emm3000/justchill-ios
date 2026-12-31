/// What each one bears of a Spend, also while it cannot be saved. `docs/product/split.md`, "The rules".
public struct SplitShares: Hashable, Sendable {
    /// In the order of the people given.
    public let others: [Share]
    /// The user's: what the others leave, spare cents included. Zero when they leave less than nothing.
    public let own: Amount
    /// How much the others add up to over the Spend. Nil when they fit in it.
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
    /// Nil when `other` is larger.
    fileprivate func minus(_ other: Amount) -> Amount? {
        other <= self ? Amount(validCents: cents - other.cents) : nil
    }
}
