extension [Category] {
    /// Which of these, already in the pad's order, fit in `room` places. `uses` holds every live one.
    public func inPadPlaces(room: Int, uses: [CategoryUse]) -> [Category] {
        guard room > 0 else { return [] }
        guard count > room else { return self }
        let first = Array(prefix(room - 1))
        let rest = Array(dropFirst(room - 1))
        let restByID = Dictionary(uniqueKeysWithValues: rest.map { ($0.id, $0) })
        let mostRecent =
            uses
            .filter { restByID[$0.categoryID] != nil }
            .max { ($0.savedAt, $0.occurredAt) < ($1.savedAt, $1.occurredAt) }
        guard let mostRecent, let recent = restByID[mostRecent.categoryID] else { return first + rest.prefix(1) }
        return first + [recent]
    }
}
