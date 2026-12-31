extension SnapshotReading {
    /// A Restore asks first, unless the phone has nothing to lose and every row of the file lands.
    public func landsWithoutAsking(over phone: Ledger) -> Bool {
        phone.isUntouched && leftOutCount == 0
    }
}
