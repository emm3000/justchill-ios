extension MonthLedger {
    /// If Inicio offers to set a limit. `docs/product/monthly-limit.md`, "The card that offers it".
    /// `isDeclined` is "Ahora no", and `isOutdated` that the ledger could not be read the last time.
    public func offersLimit(today: Day, isDeclined: Bool, isOutdated: Bool) -> Bool {
        let hasMovement = span != nil
        // A limit that was removed left its change, so it is not offered again.
        let neverHadLimit = limitChanges.isEmpty
        return hasMovement && month == today.month && neverHadLimit && !isDeclined && !isOutdated
    }
}
