public struct AccountSpending: Equatable, Sendable {
    public let account: Account
    public let isDeleted: Bool
    public let movements: Int
    public let spend: Amount
}

extension [AccountSpending] {
    init(of spends: [ListedMovement], liveAccountIDs: Set<AccountID>) {
        self = Dictionary(grouping: spends, by: \.account)
            .map { account, listed in
                AccountSpending(
                    account: account,
                    isDeleted: !liveAccountIDs.contains(account.id),
                    movements: listed.count,
                    spend: listed.map(\.movement).total(of: .spend)
                )
            }
            .sorted { $0.isListedBefore($1) }
    }
}

extension AccountSpending {
    fileprivate func isListedBefore(_ other: AccountSpending) -> Bool {
        if spend != other.spend {
            return spend > other.spend
        }
        return String.isListedBefore(
            (account.name, account.id.rawValue), (other.account.name, other.account.id.rawValue))
    }
}
