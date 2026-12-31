/// Each write is one transaction: it refuses whole, or it is stored whole.
public protocol LoanRepository: Sendable {
    /// Follows every write by itself.
    var ledger: any AsyncSequence<LoanLedger, DomainError> { get }

    /// Answers with the Loan as it was stored. An id that is already stored writes nothing, and a deleted one is refused.
    func add(_ draft: LoanDraft) async throws(DomainError) -> Loan
    /// Refuses with `changedSinceShown` when the stored Loan is not `shown`.
    func edit(_ shown: Loan, with changes: LoanChanges) async throws(DomainError)
    /// Deletes its Payments with it.
    func delete(_ id: LoanID) async throws(DomainError) -> DeletedLoan

    /// Answers with one Payment for each Loan it reached.
    /// Refuses with `changedSinceShown` when the stored Loans are not `shown`.
    func add(_ draft: PaymentDraft, to shown: PersonLoans) async throws(DomainError) -> [Payment]
    /// Refuses with `changedSinceShown` when the stored Payment is not `shown`.
    func edit(_ shown: Payment, with changes: PaymentChanges) async throws(DomainError)
    func delete(_ id: PaymentID) async throws(DomainError) -> DeletedPayment

    /// Each undo refuses with `changedSinceShown` when what it touches is not as it was left.
    func undoAdding(_ loan: Loan) async throws(DomainError)
    func undoAdding(_ payments: [Payment]) async throws(DomainError)
    /// After a delete, any write to the ledger refuses it.
    func undoDeleting(_ deleted: DeletedLoan) async throws(DomainError)
    func undoDeleting(_ deleted: DeletedPayment) async throws(DomainError)
}
