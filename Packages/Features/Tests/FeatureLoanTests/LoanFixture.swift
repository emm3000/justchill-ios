import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureLoan

struct LoanFixture {
    let lima: TimeZone
    /// Monday 28 Dec 2026, 12:00 in Lima.
    let decemberNoon: FixedClock
    let today: Day
    let ana = Person(name: "Ana Torres", key: PersonKey("Ana Torres"))

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        decemberNoon = try FixedClock("2026-12-28T17:00:00Z")
        today = try .fixture("2026-12-28")
    }

    func makeRepository(
        _ loans: [LoanWithPayments] = [],
        clock: (any WallClock)? = nil,
        writeFailure: DomainError? = nil,
        ledgerFailure: DomainError? = nil,
        writeGate: AsyncStream<Void>? = nil
    ) -> InMemoryLoanRepository {
        InMemoryLoanRepository(
            loans: loans,
            clock: clock ?? decemberNoon,
            timeZone: lima,
            writeFailure: writeFailure,
            ledgerFailure: ledgerFailure,
            writeGate: writeGate
        )
    }

    func makeNewLoanModel(
        undone: Loan? = nil, loans: InMemoryLoanRepository? = nil, clock: (any WallClock)? = nil
    ) -> NewLoanModel {
        NewLoanModel(
            undone: undone, loans: loans ?? makeRepository(), clock: clock ?? decemberNoon, timeZone: lima)
    }

    /// The pad of a Payment with Ana Torres.
    func makeNewPaymentModel(
        _ direction: LoanDirection = .lent,
        undone: [Payment] = [],
        loans: any LoanRepository,
        clock: (any WallClock)? = nil
    ) -> NewPaymentModel {
        NewPaymentModel(
            person: ana, direction: direction, undone: undone, loans: loans, clock: clock ?? decemberNoon,
            timeZone: lima)
    }

    /// The page of a debt, or of the debt of the concert.
    func makeEditLoanModel(
        _ id: String = "concert", loans: any LoanRepository, clock: (any WallClock)? = nil
    ) -> EditLoanModel {
        EditLoanModel(loanID: LoanID(id), loans: loans, clock: clock ?? decemberNoon, timeZone: lima)
    }

    /// The page of a Payment, or of the one of S/ 55.00 for the concert.
    func makeEditPaymentModel(
        _ id: String = "concert-paid-1", loans: any LoanRepository, clock: (any WallClock)? = nil
    ) -> EditPaymentModel {
        EditPaymentModel(paymentID: PaymentID(id), loans: loans, clock: clock ?? decemberNoon, timeZone: lima)
    }

    func makeDebtsModel(loans: any LoanRepository, clock: (any WallClock)? = nil) -> DebtsModel {
        DebtsModel(loans: loans, clock: clock ?? decemberNoon, timeZone: lima)
    }

    /// The page of Ana Torres.
    func makePersonDebtsModel(
        _ direction: LoanDirection = .lent, loans: any LoanRepository, clock: (any WallClock)? = nil
    ) -> PersonDebtsModel {
        PersonDebtsModel(
            person: ana,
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
