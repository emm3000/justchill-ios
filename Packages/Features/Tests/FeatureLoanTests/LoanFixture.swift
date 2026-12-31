import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureLoan

struct LoanFixture {
    let lima: TimeZone
    /// Monday 28 Dec 2026, 12:00 in Lima.
    let decemberNoon: FixedClock
    let today: Day

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-28T17:00:00Z")
        today = try .fixture("2026-12-28")
    }

    func makeRepository(
        _ loans: [LoanWithPayments] = [], ledgerFailure: DomainError? = nil
    ) -> InMemoryLoanRepository {
        InMemoryLoanRepository(loans: loans, clock: decemberNoon, timeZone: lima, ledgerFailure: ledgerFailure)
    }

    func makeDebtsModel(loans: any LoanRepository, clock: (any WallClock)? = nil) -> DebtsModel {
        DebtsModel(loans: loans, clock: clock ?? decemberNoon, timeZone: lima)
    }

    /// The page of Ana Torres.
    func makePersonDebtsModel(
        _ direction: LoanDirection = .lent, loans: any LoanRepository, clock: (any WallClock)? = nil
    ) -> PersonDebtsModel {
        PersonDebtsModel(
            person: Person(name: "Ana Torres", key: PersonKey("Ana Torres")),
            direction: direction,
            loans: loans,
            clock: clock ?? decemberNoon,
            timeZone: lima
        )
    }
}

/// When the app learns that the day changed.
enum DayChange: CaseIterable {
    case midnight, comingBack
}
