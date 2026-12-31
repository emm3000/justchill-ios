extension MonthLedger {
    public func offersLimit(today: Day, isDeclined: Bool, isOutdated: Bool) -> Bool {
        let hasMovement = span != nil
        let neverHadLimit = limitChanges.isEmpty
        return hasMovement && month == today.month && neverHadLimit && !isDeclined && !isOutdated
    }
}
