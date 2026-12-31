extension [Payment] {
    /// What was typed on the pad, when they are the Payments of one save.
    public var total: Amount {
        reduce(.zero) { $0 + $1.amount }
    }
}
