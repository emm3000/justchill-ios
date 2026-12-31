extension [Account] {
    public func startingAccount(picked: AccountID?, lastUsed: AccountID?) -> Account? {
        first { $0.id == picked } ?? first { $0.id == lastUsed } ?? first
    }
}
