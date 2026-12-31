extension [Payment] {
    public var total: Amount {
        reduce(.zero) { $0 + $1.amount }
    }
}
