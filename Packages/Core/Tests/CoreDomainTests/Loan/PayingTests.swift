import CoreDomain
import CoreTesting
import Foundation
import Testing

/// The pad of a Payment: what it says, and which Loans it covers.
struct PayingTests {
    private let lima: TimeZone
    private let now: Date
    private let ana: PersonLoans

    init() throws {
        lima = try .fixture("America/Lima")
        now = try FixedClock("2026-12-28T17:00:00Z").now
        ana = try Self.anaLoans(try AnaLoans.both())
    }

    @Test(
        "an Amount goes to the oldest Loan first",
        arguments: [
            (1, ["concert 1"]), (12_500, ["concert 12500"]), (12_501, ["concert 12500", "lunch 1"]),
            (20_000, ["concert 12500", "lunch 7500"]), (24_500, ["concert 12500", "lunch 12000"]),
        ] as [(Int64, [String])])
    func coversOldestFirst(cents: Int64, parts: [String]) throws {
        #expect(try described(ana.parts(of: Amount(cents: cents))) == parts)
    }

    @Test("nothing, or more than what is left, goes nowhere", arguments: [0, 24_501] as [Int64])
    func goesNowhere(cents: Int64) throws {
        #expect(try ana.parts(of: Amount(cents: cents)).isEmpty)
    }

    @Test("the line under the Amount says what it leaves")
    func answers() throws {
        #expect(ana.answer(to: .zero) == .noAmount)
        #expect(try ana.answer(to: Amount(cents: 1)) == .leaves(Amount(cents: 24_499)))
        #expect(try ana.answer(to: Amount(cents: 20_000)) == .leaves(Amount(cents: 4_500)))
        #expect(try ana.answer(to: Amount(cents: 24_500)) == .settles)
        #expect(try ana.answer(to: Amount(cents: 24_501)) == .aboveBalance(Amount(cents: 24_500)))
    }

    @Test("with nothing left the line says so, whatever is typed")
    func answersWhenPaid() throws {
        let paid = try Self.anaLoans([
            .fixture("paid", cents: 100, on: "2026-12-01", paid: [(100, "2026-12-02")])
        ])

        #expect(paid.answer(to: .zero) == .nothingLeft)
        #expect(try paid.answer(to: Amount(cents: 100)) == .nothingLeft)
        #expect(paid.half == nil)
    }

    @Test("on the same day the earlier hour goes first")
    func ordersByHour() throws {
        let loans = try Self.anaLoans([
            .fixture("a-later", cents: 5_000, on: "2026-12-03 12:01:00"),
            .fixture("b-earlier", cents: 5_000, on: "2026-12-03 12:00:00"),
        ])

        #expect(try described(loans.parts(of: Amount(cents: 100))) == ["b-earlier 100"])
    }

    @Test("at the same second the lower id goes first")
    func ordersByID() throws {
        let loans = try Self.anaLoans([
            .fixture("loan-2", cents: 5_000, on: "2026-12-03"), .fixture("loan-1", cents: 5_000, on: "2026-12-03"),
        ])

        #expect(try described(loans.parts(of: Amount(cents: 6_000))) == ["loan-1 5000", "loan-2 1000"])
    }

    @Test("a Loan with more paid than due lowers what can be paid")
    func countsTheOverpaid() throws {
        let loans = try Self.anaLoans([
            .fixture("over", cents: 18_000, on: "2026-11-22", paid: [(18_500, "2026-12-01")]),
            .fixture("lunch", cents: 6_500, on: "2026-12-12"),
        ])

        #expect(try described(loans.parts(of: Amount(cents: 6_000))) == ["lunch 6000"])
        #expect(try loans.answer(to: Amount(cents: 6_001)) == .aboveBalance(Amount(cents: 6_000)))
    }

    @Test(
        "half of what is left is rounded up",
        arguments: [(24_500, 12_250), (24_501, 12_251), (1, 1)] as [(Int64, Int64)])
    func halves(left: Int64, half: Int64) throws {
        let loans = try Self.anaLoans([.fixture("loan", cents: left, on: "2026-12-01")])

        #expect(loans.half?.cents == half)
    }

    @Test("each Loan reached gets a Payment of its own, all alike")
    func recordsOnePerLoan() throws {
        let payments = try record(20_000, to: ana)

        #expect(payments.map(\.loanID) == [LoanID("concert"), LoanID("lunch")])
        #expect(payments.map(\.amount.cents) == [12_500, 7_500])
        #expect(payments.map(\.method) == [.transfer, .transfer])
        #expect(payments.map(\.note) == ["Yape", "Yape"])
        #expect(try payments.map(\.paidAt) == Array(repeating: .fixture("2026-12-28 12:00:00"), count: 2))
        #expect(Set(payments.map(\.id)).count == 2)
    }

    @Test("a zero Payment is refused")
    func refusesZero() {
        #expect(throws: DomainError.zeroAmount) { try record(0, to: ana) }
    }

    @Test("a Payment above what is left is refused")
    func refusesAboveBalance() {
        #expect(throws: DomainError.paymentAboveRemaining) { try record(24_501, to: ana) }
    }

    @Test("a Payment dated after today is refused")
    func refusesTomorrow() {
        #expect(throws: DomainError.occurredAfterToday) {
            try record(100, to: ana, moment: LoanMoment(day: .fixture("2026-12-29")))
        }
    }

    @Test("a Payment is refused when the Loans are not the ones shown")
    func refusesChangedLoans() throws {
        let shown = try Self.anaLoans([
            .fixture("concert", cents: 17_000, on: "2026-11-22"), try AnaLoans.lunch(),
        ])

        #expect(throws: DomainError.changedSinceShown) { try record(100, to: shown) }
    }

    @Test("a paid Loan that was not shown is also a change")
    func refusesAnUnseenPaidLoan() throws {
        let stored = LoanLedger(
            try AnaLoans.both() + [.fixture("old", cents: 100, on: "2026-10-01", paid: [(100, "2026-10-02")])])

        #expect(throws: DomainError.changedSinceShown) { try record(100, to: ana, stored: stored) }
    }

    @Test("a Loan in the other direction does not stop a Payment")
    func ignoresTheOtherDirection() throws {
        let stored = LoanLedger(try AnaLoans.both() + [.fixture("other", .borrowed, cents: 100, on: "2026-12-01")])

        #expect(try record(100, to: ana, stored: stored).count == 1)
    }

    private func record(
        _ cents: Int64, to shown: PersonLoans, moment: LoanMoment = LoanMoment(), stored: LoanLedger? = nil
    ) throws -> [Payment] {
        let draft = PaymentDraft(
            amount: try Amount(cents: cents), method: .transfer, note: try #require(Note("Yape")), moment: moment)
        let ledger = try stored ?? LoanLedger(AnaLoans.both())
        return try ledger.payments(recording: draft, to: shown, now: now, in: lima)
    }

    private static func anaLoans(_ loans: [LoanWithPayments]) throws -> PersonLoans {
        try #require(LoanLedger(loans).loans(with: PersonKey("Ana Torres"), .lent))
    }

    private func described(_ parts: [PaymentPart]) -> [String] {
        parts.map { "\($0.loan.id.rawValue) \($0.amount.cents)" }
    }
}
