import CoreDomain
import CoreTesting
import Foundation
import Testing

struct LoanEditingTests {
    private let lima: TimeZone
    private let now: Date
    private let concert: LoanWithPayments
    private let ledger: LoanLedger

    init() throws {
        lima = try .fixture("America/Lima")
        now = try FixedClock("2026-12-28T18:45:00Z").now
        concert = try AnaLoans.concert()
        ledger = LoanLedger([
            concert,
            try AnaLoans.lunch(),
            try .fixture("luis", person: "Luis Ávila", cents: 12_000, on: "2026-12-01"),
        ])
    }

    @Test("the Total due can go down to what was paid")
    func reachesWhatWasPaid() throws {
        let edited = try edit(concert.loan, LoanChanges(principal: Amount(cents: 5_500)))

        #expect(edited.totalDue.cents == 5_500)
    }

    @Test("a Total due one cent below what was paid is refused")
    func refusesBelowPaid() {
        #expect(throws: DomainError.totalDueBelowPaid) {
            try edit(concert.loan, LoanChanges(principal: Amount(cents: 5_499)))
        }
    }

    @Test("taking the Interest away is refused when more than the Principal was paid")
    func refusesWithoutInterest() throws {
        let withInterest = try LoanWithPayments.fixture(
            "interest", cents: 20_000, interest: Interest(stored: 1_000), totalDue: 22_000, on: "2026-12-01",
            paid: [(21_000, "2026-12-02")])

        #expect(throws: DomainError.totalDueBelowPaid) {
            try LoanLedger([withInterest])
                .loan(applying: LoanChanges(interest: Interest.none), to: withInterest.loan, now: now, in: lima)
        }
    }

    @Test("a stored Total due stays while neither Principal nor Interest changes")
    func keepsStoredTotalDue() throws {
        let odd = try mismatchedLoan()

        let edited = try odd.applying(
            LoanChanges(principal: odd.principal, note: Note("Pasajes")), now: now, in: lima)

        #expect(edited.totalDue.cents == 11_111)
        #expect(edited.note == "Pasajes")
    }

    @Test("another Principal works the Total due out again")
    func recalculatesWithPrincipal() throws {
        let edited = try mismatchedLoan().applying(LoanChanges(principal: Amount(cents: 20_000)), now: now, in: lima)

        #expect(edited.totalDue.cents == 22_000)
    }

    @Test("another Interest works the Total due out again")
    func recalculatesWithInterest() throws {
        let edited = try mismatchedLoan().applying(
            LoanChanges(interest: Interest(basisPoints: 2_000)), now: now, in: lima)

        #expect(edited.totalDue.cents == 12_000)
    }

    @Test("before it is saved, the page knows whether the Total due would be less than what was paid")
    func knowsBelowPaid() throws {
        #expect(try concert.isBelowPaid(applying: LoanChanges(principal: Amount(cents: 5_499))))
        #expect(try !concert.isBelowPaid(applying: LoanChanges(principal: Amount(cents: 5_500))))
    }

    @Test("with an Interest out of range, which has its own refusal, it is not less than what was paid")
    func leavesInterestToItsOwnRefusal() throws {
        let changes = LoanChanges(interest: Interest(stored: 10_001))

        #expect(!concert.isBelowPaid(applying: changes))
        #expect(throws: DomainError.interestOutOfRange) {
            try ledger.loan(applying: changes, to: concert.loan, now: now, in: lima)
        }
    }

    @Test("a value that is already stored is no change")
    func leavesStoredValuesOut() throws {
        let stored = try LoanWithPayments.fixture(
            "a", cents: 10_000, interest: Interest(stored: 1_000), note: "Pasajes ", on: "2026-12-01"
        ).loan
        let same = try LoanChanges(
            person: stored.person, principal: stored.principal, interest: stored.interest, note: Note("Pasajes"),
            day: .fixture("2026-12-01"))

        #expect(same.differing(from: stored).isEmpty)
    }

    @Test("a value that differs from the stored one is a change, another spelling of the name included")
    func keepsDifferentValues() throws {
        let changes = try LoanChanges(
            person: Person(typed: "ana torres"), principal: Amount(cents: 100), interest: Interest(stored: 50),
            note: Note("Pan"), day: .fixture("2026-11-23"))

        #expect(changes.differing(from: concert.loan) == changes)
    }

    @Test("a zero Principal is refused")
    func refusesZero() {
        #expect(throws: DomainError.zeroAmount) { try edit(concert.loan, LoanChanges(principal: .zero)) }
    }

    @Test("another day keeps the hour")
    func keepsHour() throws {
        let edited = try edit(concert.loan, LoanChanges(day: .fixture("2026-11-23")))

        #expect(edited.lentAt == (try .fixture("2026-11-23 12:00:00")))
    }

    @Test("a day after today is refused")
    func refusesTomorrow() {
        #expect(throws: DomainError.occurredAfterToday) {
            try edit(concert.loan, LoanChanges(day: .fixture("2026-12-29")))
        }
    }

    @Test("its own Person can be written in another way")
    func changesSpelling() throws {
        let edited = try edit(concert.loan, LoanChanges(person: Person(typed: "ana torres")))

        #expect(edited.person.name == "ana torres")
    }

    @Test("another Person who is known takes the name they are shown with")
    func takesKnownName() throws {
        let edited = try edit(concert.loan, LoanChanges(person: Person(typed: "luis avila")))

        #expect(edited.person.name == "Luis Ávila")
    }

    @Test("a Loan cannot change to Tú")
    func refusesTheUser() {
        #expect(throws: DomainError.personIsUser) {
            try edit(concert.loan, LoanChanges(person: Person(name: "Tú", key: PersonKey("Tú"))))
        }
    }

    @Test("a Loan that came with Tú takes every other change")
    func editsAStoredUser() throws {
        let stored = try LoanWithPayments.fixture("copy", person: "Tú", cents: 100, on: "2026-12-01").loan

        let edited = try stored.applying(LoanChanges(note: Note("Pan")), now: now, in: lima)

        #expect(edited.note == "Pan")
        #expect(edited.person == stored.person)
    }

    @Test("a Loan that changed since it was shown is refused")
    func refusesAChangedLoan() throws {
        let shown = try LoanWithPayments.fixture("concert", cents: 17_000, on: "2026-11-22").loan

        #expect(throws: DomainError.changedSinceShown) { try edit(shown, LoanChanges(note: Note("Pan"))) }
    }

    @Test("a Loan that is no longer there is refused")
    func refusesAMissingLoan() throws {
        let gone = try LoanWithPayments.fixture("gone", cents: 100, on: "2026-11-22").loan

        #expect(throws: DomainError.changedSinceShown) { try edit(gone, LoanChanges(note: Note("Pan"))) }
    }

    private func edit(_ shown: Loan, _ changes: LoanChanges) throws -> Loan {
        try ledger.loan(applying: changes, to: shown, now: now, in: lima)
    }

    private func mismatchedLoan() throws -> Loan {
        try LoanWithPayments.fixture(
            "odd", cents: 10_000, interest: Interest(stored: 1_000), totalDue: 11_111, on: "2026-12-01"
        ).loan
    }
}
