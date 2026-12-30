import CoreDomain
import Foundation
import Observation

@Observable
public final class MonthModel {
    public let month: Month
    public let today: OccurredAt
    public private(set) var presentation: MonthPresentation?
    public private(set) var failure: DomainError?

    private let movements: any MovementRepository

    public init(movements: any MovementRepository, clock: any WallClock, zone: TimeZone) {
        let today: OccurredAt = OccurredAt(clock.now, in: zone)
        self.today = today
        month = today.month
        self.movements = movements
    }

    public func observe() async {
        do {
            for try await monthMovements: [Movement] in movements.movements(in: month) {
                presentation = MonthPresentation(monthMovements)
            }
        } catch {
            guard !Task.isCancelled else { return }
            failure = error
        }
    }

    public func dismissFailure() {
        failure = nil
    }
}
