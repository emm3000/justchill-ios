public struct CountedAccount: Hashable, Sendable {
    public let account: Account
    public let movements: Int

    public init(account: Account, movements: Int) {
        self.account = account
        self.movements = movements
    }
}
