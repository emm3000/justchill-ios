extension Split {
    /// The first of `SplitRefusal` that applies. Nil when the Spend can be split into these Shares.
    static func refusal(of spend: Movement, into shares: SplitShares) -> SplitRefusal? {
        let people = shares.others.map(\.person)
        if spend.type != .spend { return .notASpend }
        if people.isEmpty { return .nobodyElse }
        if people.contains(where: \.name.withoutOuterSpaces.isEmpty) { return .blankName }
        if people.contains(where: \.isUser) { return .personIsUser }
        if Set(people.map(\.key)).count < people.count { return .repeatedPerson }
        if let excess = shares.excess { return .sharesAboveSpend(by: excess) }
        if shares.others.contains(where: { $0.amount == .zero }) { return .zeroShare }
        if shares.own == .zero { return .zeroOwnShare }
        return nil
    }
}
