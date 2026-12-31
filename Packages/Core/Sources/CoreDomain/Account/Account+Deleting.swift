extension [Account] {
    /// Why one of these live Accounts, with that many live Movements, is not deleted. Nil when it is.
    public func deletionRefusal(movements: Int) -> DomainError? {
        guard count > 1 else { return .onlyAccount }
        guard movements == 0 else { return .accountInUse(movements: movements) }
        return nil
    }
}
