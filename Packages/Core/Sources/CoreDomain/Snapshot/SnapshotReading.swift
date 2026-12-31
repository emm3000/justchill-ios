public struct SnapshotReading: Equatable, Sendable {
    public let snapshot: Snapshot
    public let leftOutCount: Int

    public init(snapshot: Snapshot, leftOutCount: Int) {
        self.snapshot = snapshot
        self.leftOutCount = leftOutCount
    }
}
