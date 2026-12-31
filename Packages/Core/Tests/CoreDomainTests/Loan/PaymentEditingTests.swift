import CoreDomain
import CoreTesting
import Foundation
import Testing

/// What the page of a Payment saves.
struct PaymentEditingTests {
    private let lima: TimeZone
    private let now: Date
    private let concert: LoanWithPayments
    private let payment: Payment

    init() throws {
        lima = try .fixture("America/Lima")
        now = try FixedClock("2026-12-28T18:45:00Z").now
        concert = try AnaLoans.concert()
        payment = concert.payments[0]
    }

    @Test("a Payment can fill its Loan")
    func fillsTheLoan() throws {
        #expect(try edit(PaymentChanges(amount: Amount(cents: 18_000))).amount.cents == 18_000)
    }

    @Test("a Payment one cent above what its Loan takes is refused")
    func refusesAboveTheLoan() {
        #expect(throws: DomainError.paymentAboveRemaining) {
            try edit(PaymentChanges(amount: Amount(cents: 18_001)))
        }
    }

    @Test("what fits leaves out the other Payments")
    func leavesOthersOut() throws {
        let twicePaid = try LoanWithPayments.fixture(
            "concert", cents: 18_000, on: "2026-11-22", paid: [(5_500, "2026-12-20"), (10_000, "2026-12-21")])

        #expect(twicePaid.room(for: PaymentID("concert-paid-1")).cents == 8_000)
    }

    @Test("nothing fits when the others already pay it whole")
    func hasNoRoom() throws {
        let overpaid = try LoanWithPayments.fixture(
            "concert", cents: 18_000, on: "2026-11-22", paid: [(5_500, "2026-12-20"), (18_500, "2026-12-21")])

        #expect(overpaid.room(for: PaymentID("concert-paid-1")) == .zero)
    }

    @Test("another day keeps the hour")
    func keepsHour() throws {
        #expect(
            try edit(PaymentChanges(day: .fixture("2026-12-21"))).paidAt == .fixture("2026-12-21 12:00:00"))
    }

    @Test("a day after today is refused")
    func refusesTomorrow() {
        #expect(throws: DomainError.occurredAfterToday) {
            try edit(PaymentChanges(day: .fixture("2026-12-29")))
        }
    }

    @Test("a zero Amount is refused")
    func refusesZero() {
        #expect(throws: DomainError.zeroAmount) { try edit(PaymentChanges(amount: .zero)) }
    }

    @Test("what is not changed stays as it is stored")
    func keepsTheRest() throws {
        let edited = try edit(PaymentChanges(method: .transfer))

        #expect(edited.method == .transfer)
        #expect(edited.id == payment.id)
        #expect(edited.loanID == payment.loanID)
        #expect(edited.amount == payment.amount)
        #expect(edited.paidAt == payment.paidAt)
    }

    @Test("a Payment that changed since it was shown is refused")
    func refusesAChangedPayment() throws {
        let shown = try payment.applying(PaymentChanges(amount: Amount(cents: 100)), now: now, in: lima)

        #expect(throws: DomainError.changedSinceShown) {
            try LoanLedger([concert]).payment(
                applying: PaymentChanges(method: .transfer), to: shown, now: now, in: lima)
        }
    }

    private func edit(_ changes: PaymentChanges) throws -> Payment {
        try LoanLedger([concert]).payment(applying: changes, to: payment, now: now, in: lima)
    }
}
