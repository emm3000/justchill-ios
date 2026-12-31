public struct MovementDay: Equatable, Sendable {
    public let day: Day
    public let spend: Amount?
    public let movements: [ListedMovement]
}

extension [ListedMovement] {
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
