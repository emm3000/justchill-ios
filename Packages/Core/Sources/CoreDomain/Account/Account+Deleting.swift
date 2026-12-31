extension [Account] {
    public func deletionRefusal(movements: Int) -> DomainError? {
        guard count > 1 else { return .onlyAccount }
        guard movements == 0 else { return .accountInUse(movements: movements) }
        return nil
    }
}
