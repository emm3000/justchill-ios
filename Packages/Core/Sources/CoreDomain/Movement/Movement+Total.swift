extension [Movement] {
    /// The Amounts of one type added up.
    public func total(of type: MovementType) -> Amount {
        filter { $0.type == type }.reduce(.zero) { $0 + $1.amount }
    }
}
