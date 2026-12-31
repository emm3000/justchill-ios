import CoreDomain
import CoreTesting
import Foundation
import Testing

/// The lists of Deudas, and who is offered on the pad of a new debt.
struct LoanLedgerPeopleTests {
    @Test("each direction has its own total, never one minus the other")
    func keepsTotalsApart() throws {
        let ledger = LoanLedger(try AnaLoans.both() + [luis(), rosa()])

        #expect(ledger.total(.lent)?.cents == 36_500)
        #expect(ledger.total(.borrowed)?.cents == 8_000)
        #expect(people(ledger, .lent) == ["Ana Torres 24500", "Luis 12000"])
        #expect(people(ledger, .borrowed) == ["Rosa 8000"])
    }

    @Test("a Person open in both directions is in both lists")
    func listsTwice() throws {
        let ledger = LoanLedger(try AnaLoans.both() + [.fixture("other", .borrowed, cents: 4_000, on: "2026-12-14")])

        #expect(people(ledger, .lent) == ["Ana Torres 24500"])
        #expect(people(ledger, .borrowed) == ["Ana Torres 4000"])
        #expect(ledger.settledPeople.isEmpty)
    }

    @Test("with nothing open there is no total")
    func hasNoTotal() throws {
        #expect(LoanLedger([try paid("Juan", .lent, on: "2026-12-20")]).total(.lent) == nil)
    }

    @Test("somebody who was paid too much does not lower what the others owe")
    func ignoresOverpaidInTheTotal() throws {
        let overpaid = try LoanWithPayments.fixture(
            "over", person: "Juan", cents: 100, on: "2026-12-01", paid: [(500, "2026-12-02")])

        #expect(LoanLedger([overpaid, try luis()]).total(.lent)?.cents == 12_000)
    }

    @Test("people with the same left go by Person key")
    func breaksTiesByKey() throws {
        let ledger = LoanLedger([
            try .fixture("1", person: "Luis", cents: 5_000, on: "2026-12-01"),
            try .fixture("2", person: "ana", cents: 5_000, on: "2026-12-02"),
        ])

        #expect(people(ledger, .lent) == ["ana 5000", "Luis 5000"])
    }

    @Test("somebody paid in both directions is one row, the one that finished last")
    func settlesOnce() throws {
        let ledger = LoanLedger([
            try paid("Juan", .lent, on: "2026-11-05"), try paid("Juan", .borrowed, on: "2026-12-20"),
        ])

        #expect(settled(ledger) == ["Juan Borrowed"])
    }

    @Test("with both finished the same day the row is Lent, whatever the hour")
    func prefersLent() throws {
        let ledger = LoanLedger([
            try paid("Juan", .lent, on: "2026-12-20 09:00:00"), try paid("Juan", .borrowed, on: "2026-12-20 18:00:00"),
        ])

        #expect(settled(ledger) == ["Juan Lent"])
    }

    @Test("somebody still open in one direction is not paid")
    func leavesOpenPeopleOut() throws {
        let ledger = LoanLedger([try paid("Rosa", .lent, on: "2026-12-20"), try rosa()])

        #expect(ledger.settledPeople.isEmpty)
        #expect(people(ledger, .borrowed) == ["Rosa 8000"])
    }

    @Test("the one who finished last goes first, and those with no Payment at the end")
    func ordersSettled() throws {
        let ledger = LoanLedger([
            try .fixture("copy", person: "Beto", cents: 100, totalDue: 0, on: "2026-12-27"),
            try paid("Caro", .lent, on: "2026-11-05"),
            try paid("Zoe", .lent, on: "2026-12-20"),
        ])

        #expect(settled(ledger) == ["Zoe Lent", "Caro Lent", "Beto Lent"])
    }

    @Test("the name shown is the one of the latest Loan, in either direction")
    func showsLatestName() throws {
        let ledger = LoanLedger([
            try .fixture("old", person: "Ana Torres", cents: 100, on: "2026-12-01"),
            try .fixture("new", .borrowed, person: "ANA TORRES", cents: 100, on: "2026-12-02"),
        ])

        #expect(people(ledger, .lent) == ["ANA TORRES 100"])
    }

    @Test("with the same date the name is the one saved first, then the lower id")
    func breaksNameTies() throws {
        let saved = Date(timeIntervalSince1970: 100)
        let ledger = LoanLedger([
            try .fixture("a", person: "ANA", cents: 1, on: "2026-12-01", savedAt: saved.addingTimeInterval(1)),
            try .fixture("c", person: "Ana", cents: 1, on: "2026-12-01", savedAt: saved),
            try .fixture("b", person: "ana", cents: 1, on: "2026-12-01", savedAt: saved),
        ])

        #expect(ledger.person(PersonKey("ana"))?.name == "ana")
    }

    @Test("the pad offers first who has a Loan in its direction")
    func offersByDirection() throws {
        let ledger = LoanLedger(
            try AnaLoans.both() + [luis(), rosa(), paid("Juan", .lent, on: "2026-12-20")])

        #expect(ledger.offered(for: .lent).map(\.name) == ["Ana Torres", "Luis", "Juan", "Rosa"])
        #expect(ledger.offered(for: .borrowed).map(\.name) == ["Rosa", "Ana Torres", "Luis", "Juan"])
    }

    @Test("in the first group only the direction chosen counts")
    func ignoresTheOtherDirection() throws {
        let ledger = LoanLedger([
            try .fixture("luis", person: "Luis", cents: 2_000, on: "2026-12-01"),
            try paid("Juan", .lent, on: "2026-12-20"),
            try .fixture("juan", .borrowed, person: "Juan", cents: 8_000, on: "2026-12-01"),
        ])

        #expect(ledger.offered(for: .lent).map(\.name) == ["Luis", "Juan"])
        #expect(ledger.offered(for: .borrowed).map(\.name) == ["Juan", "Luis"])
    }

    @Test("the Person of the debt brought back goes first, once")
    func offersRestoredPersonFirst() throws {
        let ledger = LoanLedger(try AnaLoans.both() + [luis()])

        #expect(try ledger.offered(for: .lent, first: Person(typed: "luis")).map(\.name) == ["Luis", "Ana Torres"])
    }

    @Test("the Person of the debt brought back is offered with no Loan left")
    func offersRestoredStranger() throws {
        #expect(try LoanLedger([]).offered(for: .lent, first: Person(typed: "Dana")).map(\.name) == ["Dana"])
    }

    @Test("Tú is never offered, though a copy brought it")
    func neverOffersTheUser() throws {
        let stored = try LoanWithPayments.fixture("copy", person: "Tú", cents: 100, on: "2026-12-01")

        #expect(LoanLedger([stored]).offered(for: .lent, first: stored.loan.person).isEmpty)
    }

    private func luis() throws -> LoanWithPayments {
        try .fixture("luis", person: "Luis", cents: 12_000, on: "2026-12-01")
    }

    private func rosa() throws -> LoanWithPayments {
        try .fixture("rosa", .borrowed, person: "Rosa", cents: 8_000, on: "2026-12-01")
    }

    private func paid(_ person: String, _ direction: LoanDirection, on day: String) throws -> LoanWithPayments {
        try .fixture(
            "\(person)-\(direction.rawValue)", direction, person: person, cents: 1_000, on: "2026-10-01",
            paid: [(1_000, day)])
    }

    private func people(_ ledger: LoanLedger, _ direction: LoanDirection) -> [String] {
        ledger.people(owing: direction).map { "\($0.person.name) \($0.balance.cents)" }
    }

    private func settled(_ ledger: LoanLedger) -> [String] {
        ledger.settledPeople.map { "\($0.person.name) \($0.direction.rawValue)" }
    }
}
