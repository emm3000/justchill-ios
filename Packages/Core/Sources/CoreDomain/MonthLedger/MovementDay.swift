/// One day of a Month's list, with its Movements in the order they are shown.
public struct MovementDay: Equatable, Sendable {
    public let day: Day
    /// Nil on a day with only Incomes, which shows no total.
    public let spend: Amount?
    public let movements: [ListedMovement]
}

extension [ListedMovement] {
    /// Newest day first. Days without Movements are not there.
    public var days: [MovementDay] {
        Dictionary(grouping: self) { Day($0.movement.occurredAt) }
            .sorted { $0.key > $1.key }
            .map { MovementDay(of: $0.key, movements: $0.value) }
    }
}

extension MovementDay {
    fileprivate init(of day: Day, movements: [ListedMovement]) {
        let spends = movements.map(\.movement).filter { $0.type == .spend }
        self.init(
            day: day,
            spend: spends.isEmpty ? nil : spends.total(of: .spend),
            movements: movements.sorted { $0.movement.isShownBefore($1.movement) }
        )
    }
}

extension Movement {
    fileprivate func isShownBefore(_ other: Movement) -> Bool {
        guard occurredAt == other.occurredAt else { return occurredAt > other.occurredAt }
        return id.rawValue < other.id.rawValue
    }
}
