import Foundation

extension [Category] {
    /// The Categories of one type, most useful first. Nothing saved in the Month of `now` moves them.
    public func inPadOrder(
        of type: CategoryType,
        uses: [CategoryUse],
        now: Date,
        in zone: TimeZone
    ) -> [Category] {
        let counted = Dictionary(grouping: uses.counted(now: now, in: zone), by: \.categoryID)
        return filter { $0.type == type }.sorted { first, second in
            let firstUses = counted[first.id, default: []]
            let secondUses = counted[second.id, default: []]
            if firstUses.count != secondUses.count {
                return firstUses.count > secondUses.count
            }
            let firstLatest = firstUses.map(\.occurredAt).max()
            let secondLatest = secondUses.map(\.occurredAt).max()
            if let firstLatest, let secondLatest, firstLatest != secondLatest {
                return firstLatest > secondLatest
            }
            if first.createdAt != second.createdAt {
                return first.createdAt < second.createdAt
            }
            return first.name.compare(second.name, options: [.caseInsensitive, .diacriticInsensitive])
                == .orderedAscending
        }
    }
}

extension [CategoryUse] {
    private static let monthsCounted = 3

    /// The uses dated in the three Months before the current one and saved before it began.
    fileprivate func counted(now: Date, in zone: TimeZone) -> [CategoryUse] {
        let current = OccurredAt(now, in: zone).month
        let first = (1...Self.monthsCounted).reduce(current) { month, _ in month.previous }
        return filter { use in
            use.occurredAt >= first.start
                && use.occurredAt < current.start
                && OccurredAt(use.savedAt, in: zone) < current.start
        }
    }
}
