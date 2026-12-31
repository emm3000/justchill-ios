extension Movement {
    /// Latest first in every list. On the same second the id decides, so the order never changes between reads.
    func isShownBefore(_ other: Movement) -> Bool {
        guard occurredAt == other.occurredAt else { return occurredAt > other.occurredAt }
        return id < other.id
    }
}
