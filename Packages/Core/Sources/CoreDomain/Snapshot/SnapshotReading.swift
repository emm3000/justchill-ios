/// What came out of a file: what will land, and how many of its rows will not.
public struct SnapshotReading: Equatable, Sendable {
    public let snapshot: Snapshot
    /// Rows that mean nothing, such as a Movement with no real date. The person is told how many.
    public let leftOutCount: Int

    public init(snapshot: Snapshot, leftOutCount: Int) {
        self.snapshot = snapshot
        self.leftOutCount = leftOutCount
    }
}
