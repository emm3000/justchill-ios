import Foundation

extension [Category] {
    public func inPadOrder(
        of type: CategoryType,
        uses: [CategoryUse],
        now: Date,
        in timeZone: TimeZone
    ) -> [Category] {
        let counted = Dictionary(grouping: uses.counted(now: now, in: timeZone), by: \.categoryID)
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

    fileprivate func counted(now: Date, in timeZone: TimeZone) -> [CategoryUse] {
        let current = OccurredAt(now, in: timeZone).month
        let first = (1...Self.monthsCounted).reduce(current) { month, _ in month.previous }
        // From every use, before any is left out: a Restore is known by two saved at the same instant, and the other
        // one can be of the other type or of any date.
        let restoredAt = instantsOfRestores
        return filter { use in
            use.occurredAt >= first.start
                && use.occurredAt < current.start
                && (OccurredAt(use.savedAt, in: timeZone) < current.start || restoredAt.contains(use.savedAt))
        }
    }

    private var instantsOfRestores: Set<Date> {
        Set(Dictionary(grouping: self, by: \.savedAt).filter { $0.value.count > 1 }.keys)
    }
}
