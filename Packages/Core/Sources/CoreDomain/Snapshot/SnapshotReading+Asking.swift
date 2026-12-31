extension SnapshotReading {
    public func landsWithoutAsking(over phone: Ledger) -> Bool {
        phone.isUntouched && leftOutCount == 0
    }
}
