import CoreDomain

public struct MonthPresentation: Equatable, Sendable {
    public let spend: Amount
    public let income: Amount
    public let days: [DayPresentation]

    public init(_ movements: [Movement]) {
        spend = movements.total(of: .spend)
        income = movements.total(of: .income)
        days = movements.newestFirst.groupedByDay
    }
}

public struct DayPresentation: Equatable, Sendable, Identifiable {
    public let day: Int
    public let movements: [Movement]

    public var id: Int {
        day
    }
}

extension [Movement] {
    fileprivate func total(of type: MovementType) -> Amount {
        filter { (movement: Movement) -> Bool in movement.type == type }
            .reduce(Amount.zero) { (total: Amount, movement: Movement) -> Amount in total + movement.amount }
    }

    fileprivate var newestFirst: [Movement] {
        sorted { (lhs: Movement, rhs: Movement) -> Bool in
            guard lhs.occurredAt == rhs.occurredAt else { return lhs.occurredAt > rhs.occurredAt }
            return lhs.id.rawValue < rhs.id.rawValue
        }
    }

    fileprivate var groupedByDay: [DayPresentation] {
        reduce(into: [DayPresentation]()) { (days: inout [DayPresentation], movement: Movement) in
            guard let last: DayPresentation = days.last, last.day == movement.occurredAt.day else {
                days.append(DayPresentation(day: movement.occurredAt.day, movements: [movement]))
                return
            }
            days[days.count - 1] = DayPresentation(day: last.day, movements: last.movements + [movement])
        }
    }
}
