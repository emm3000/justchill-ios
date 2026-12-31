extension [Account] {
    /// The Account the pad starts with. These come in the order they were created.
    public func startingAccount(picked: AccountID?, lastUsed: AccountID?) -> Account? {
        first { $0.id == picked } ?? first { $0.id == lastUsed } ?? first
    }
}
