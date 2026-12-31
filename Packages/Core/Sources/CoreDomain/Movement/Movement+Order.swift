extension Movement {
    func isShownBefore(_ other: Movement) -> Bool {
        guard occurredAt == other.occurredAt else { return occurredAt > other.occurredAt }
        return id < other.id
    }
}
