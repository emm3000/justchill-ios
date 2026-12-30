import Foundation

public struct GetFrequentCombosUseCase: Sendable {
    private static let windowDays: Int = 90

    private let movements: any MovementRepository
    private let clock: any WallClock
    private let zone: TimeZone

    public init(movements: any MovementRepository, clock: any WallClock, zone: TimeZone) {
        self.movements = movements
        self.clock = clock
        self.zone = zone
    }

    public func callAsFunction() -> any AsyncSequence<[FrequentCombo], DomainError> {
        rankedCombos(of: movements.categorizedMovements(from: windowStart))
    }

    private func rankedCombos<WindowMovements: AsyncSequence<[Movement], DomainError>>(
        of windowMovements: WindowMovements
    ) -> any AsyncSequence<[FrequentCombo], DomainError> {
        windowMovements.map { (movements: [Movement]) -> [FrequentCombo] in movements.rankedFrequentCombos() }
    }

    private var windowStart: OccurredAt {
        let calendar: Calendar = Calendar.wallClock(in: zone)
        let startOfToday: Date = calendar.startOfDay(for: clock.now)
        guard let windowStartInstant: Date = calendar.date(byAdding: .day, value: -Self.windowDays, to: startOfToday)
        else {
            preconditionFailure("Gregorian day arithmetic on a valid date cannot fail")
        }
        return OccurredAt(windowStartInstant, in: zone)
    }
}

private struct FrequentComboAggregate {
    var count: Int
    var latestOccurredAt: OccurredAt
}

extension [Movement] {
    fileprivate func rankedFrequentCombos() -> [FrequentCombo] {
        var aggregates: [FrequentCombo: FrequentComboAggregate] = [:]
        for movement: Movement in self {
            guard let categoryID: CategoryID = movement.categoryID else { continue }
            let combo: FrequentCombo = FrequentCombo(
                accountID: movement.accountID, categoryID: categoryID, type: movement.type)
            if var aggregate: FrequentComboAggregate = aggregates[combo] {
                aggregate.count += 1
                aggregate.latestOccurredAt = Swift.max(aggregate.latestOccurredAt, movement.occurredAt)
                aggregates[combo] = aggregate
            } else {
                aggregates[combo] = FrequentComboAggregate(count: 1, latestOccurredAt: movement.occurredAt)
            }
        }

        return
            aggregates
            .sorted {
                (
                    lhs: (key: FrequentCombo, value: FrequentComboAggregate),
                    rhs: (key: FrequentCombo, value: FrequentComboAggregate)
                ) -> Bool in
                if lhs.value.count != rhs.value.count { return lhs.value.count > rhs.value.count }
                if lhs.value.latestOccurredAt != rhs.value.latestOccurredAt {
                    return lhs.value.latestOccurredAt > rhs.value.latestOccurredAt
                }
                if lhs.key.accountID.rawValue != rhs.key.accountID.rawValue {
                    return lhs.key.accountID.rawValue < rhs.key.accountID.rawValue
                }
                if lhs.key.categoryID.rawValue != rhs.key.categoryID.rawValue {
                    return lhs.key.categoryID.rawValue < rhs.key.categoryID.rawValue
                }
                return lhs.key.type.rawValue < rhs.key.type.rawValue
            }
            .map { (entry: (key: FrequentCombo, value: FrequentComboAggregate)) -> FrequentCombo in entry.key }
    }
}
