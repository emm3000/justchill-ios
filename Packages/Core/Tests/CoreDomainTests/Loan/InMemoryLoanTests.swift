import CoreDomain
import CoreTesting
import Foundation
import Testing

/// The fake refuses and undoes as the database does.
struct InMemoryLoanTests {
    private let repository: InMemoryLoanRepository
    private let ana: PersonLoans

    init() throws {
        repository = InMemoryLoanRepository(
            loans: try AnaLoans.both(),
            clock: try FixedClock("2026-12-28T17:00:00Z"),
            timeZone: try .fixture("America/Lima")
        )
        ana = try #require(repository.stored.loans(with: PersonKey("Ana Torres"), .lent))
    }

    @Test("undoing a Payment in the fake takes away every part of it")
    func undoesAPayment() async throws {
        let before = repository.stored
        let payments = try await repository.add(payment(20_000), to: ana)
        #expect(repository.stored.loans.map(\.remaining.cents) == [0, 4_500])

        try await repository.undoAdding(payments)

        #expect(repository.stored == before)
    }

    @Test("a Payment is refused by the fake after the Loans changed")
    func refusesChangedLoans() async throws {
        _ = try await repository.add(payment(100), to: ana)

        await #expect(throws: DomainError.changedSinceShown) { try await repository.add(payment(100), to: ana) }
    }

    @Test("undoing a delete in the fake brings the Loan and its Payments back")
    func undoesADelete() async throws {
        let before = repository.stored
        let deleted = try await repository.delete(LoanID("concert"))
        #expect(repository.stored.loans.map(\.loan.id) == [LoanID("lunch")])

        try await repository.undoDeleting(deleted)

        #expect(repository.stored == before)
    }

    @Test("the fake refuses the id of a deleted Loan")
    func refusesADeletedID() async throws {
        let draft = LoanDraft(
            id: LoanID("concert"), direction: .lent, person: try Person(typed: "Ana Torres"),
            principal: try Amount(cents: 100), interest: .none, note: .none, moment: LoanMoment())
        _ = try await repository.delete(LoanID("concert"))

        await #expect(throws: DomainError.changedSinceShown) { try await repository.add(draft) }
        #expect(repository.stored.loans.map(\.loan.id) == [LoanID("lunch")])
    }

    @Test("a write after a delete ends its undo in the fake")
    func refusesALateUndo() async throws {
        let deleted = try await repository.delete(PaymentID("concert-paid-1"))
        _ = try await repository.delete(LoanID("lunch"))

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
    }

    @Test("the fake can fail a read after its first value", .timeLimit(.minutes(1)))
    func failsAfterAValue() async throws {
        var iterator: any AsyncIteratorProtocol<LoanLedger, DomainError> = repository.ledger.makeAsyncIterator()
        _ = try #require(try await iterator.next(isolation: #isolation))

        repository.failLedgerReads(with: .storageFailure)

        await #expect(throws: DomainError.storageFailure) {
            _ = try await iterator.next(isolation: #isolation)
        }
    }

    private func payment(_ cents: Int64) throws -> PaymentDraft {
        PaymentDraft(amount: try Amount(cents: cents), method: .cash, note: .none, moment: LoanMoment())
    }
}
