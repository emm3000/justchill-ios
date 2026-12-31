import CoreDomain
import CoreTesting
import Foundation
import Testing

/// What the pad of a new debt saves.
struct LoanRecordingTests {
    private let lima: TimeZone
    /// 28 Dec 2026, 13:45 in Lima.
    private let earlyAfternoon: Date
    /// 29 Dec 2026, 00:05 in Lima.
    private let justAfterMidnight: Date

    init() throws {
        lima = try .fixture("America/Lima")
        earlyAfternoon = try FixedClock("2026-12-28T18:45:00Z").now
        justAfterMidnight = try FixedClock("2026-12-29T05:05:00Z").now
    }

    @Test("a Loan keeps what the draft collected")
    func keepsDraft() throws {
        let loan = try Loan(
            recording: draft(.borrowed, cents: 20_000, interest: 750, note: "Pasajes"), now: earlyAfternoon, in: lima)

        #expect(loan.id == LoanID("new"))
        #expect(loan.direction == .borrowed)
        #expect(loan.person.name == "Ana Torres")
        #expect(loan.principal.cents == 20_000)
        #expect(loan.interest.basisPoints == 750)
        #expect(loan.totalDue.cents == 21_500)
        #expect(loan.note == "Pasajes")
        #expect(loan.lentAt == (try .fixture("2026-12-28 13:45:00")))
    }

    @Test("an untouched day is the day of the tap")
    func takesDayOfTap() throws {
        let loan = try Loan(recording: draft(), now: justAfterMidnight, in: lima)

        #expect(loan.lentAt == (try .fixture("2026-12-29 00:05:00")))
    }

    @Test("a picked day has the hour of the tap")
    func keepsPickedDay() throws {
        let moment = LoanMoment(day: try .fixture("2026-12-28"))

        let loan = try Loan(recording: draft(moment: moment), now: justAfterMidnight, in: lima)

        #expect(loan.lentAt == (try .fixture("2026-12-28 00:05:00")))
    }

    @Test("the pad that Deshacer brought back saves with the date it had")
    func keepsRestoredDate() throws {
        let moment = LoanMoment(kept: try .fixture("2026-12-28 13:45:00"))

        let loan = try Loan(recording: draft(moment: moment), now: justAfterMidnight, in: lima)

        #expect(loan.lentAt == (try .fixture("2026-12-28 13:45:00")))
    }

    @Test("the pad that Deshacer brought back keeps its hour with another day picked")
    func keepsRestoredHour() throws {
        let moment = LoanMoment(day: try .fixture("2026-12-20"), kept: try .fixture("2026-12-28 13:45:00"))

        let loan = try Loan(recording: draft(moment: moment), now: justAfterMidnight, in: lima)

        #expect(loan.lentAt == (try .fixture("2026-12-20 13:45:00")))
    }

    @Test("a day after today is refused, though UTC is already there")
    func refusesTomorrow() throws {
        let lateNight = try FixedClock("2026-12-29T04:30:00Z").now
        let tomorrow = LoanMoment(day: try .fixture("2026-12-29"))

        #expect(throws: DomainError.occurredAfterToday) {
            try Loan(recording: draft(moment: tomorrow), now: lateNight, in: lima)
        }
    }

    @Test("a zero Principal is refused")
    func refusesZero() {
        #expect(throws: DomainError.zeroAmount) {
            try Loan(recording: draft(cents: 0), now: earlyAfternoon, in: lima)
        }
    }

    @Test("a stored Tú cannot be the Person of a new Loan")
    func refusesTheUser() {
        #expect(throws: DomainError.personIsUser) {
            try Loan(
                recording: draft(person: Person(name: "Tú", key: PersonKey("Tú"))), now: earlyAfternoon, in: lima)
        }
    }

    @Test("a known Person keeps the name they are shown with")
    func keepsKnownName() throws {
        let ledger = LoanLedger(try AnaLoans.both())

        let loan = try ledger.loan(
            recording: draft(person: Person(typed: "ana torres")), now: earlyAfternoon, in: lima)

        #expect(loan.person.name == "Ana Torres")
    }

    @Test("somebody new keeps the name as it was typed")
    func keepsNewName() throws {
        let ledger = LoanLedger(try AnaLoans.both())

        let loan = try ledger.loan(recording: draft(person: Person(typed: "luis")), now: earlyAfternoon, in: lima)

        #expect(loan.person.name == "luis")
    }

    private func draft(
        _ direction: LoanDirection = .lent,
        person: Person? = nil,
        cents: Int64 = 5_000,
        interest: Int = 0,
        note: String = "",
        moment: LoanMoment = LoanMoment()
    ) throws -> LoanDraft {
        LoanDraft(
            id: LoanID("new"),
            direction: direction,
            person: try person ?? Person(typed: "Ana Torres"),
            principal: try Amount(cents: cents),
            interest: try #require(Interest(basisPoints: interest)),
            note: try #require(Note(note)),
            moment: moment
        )
    }
}
