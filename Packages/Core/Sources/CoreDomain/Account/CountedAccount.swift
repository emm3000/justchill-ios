/// A row of "Con qué pagas": an Account and how many live Movements name it, of every Month.
public struct CountedAccount: Hashable, Sendable {
    public let account: Account
    public let movements: Int

    public init(account: Account, movements: Int) {
        self.account = account
        self.movements = movements
    }
}
