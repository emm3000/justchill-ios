public protocol LoanRepository: Sendable {
    var ledger: any AsyncSequence<LoanLedger, DomainError> { get }

    func add(_ draft: LoanDraft) async throws(DomainError) -> Loan
    func edit(_ shown: Loan, with changes: LoanChanges) async throws(DomainError)
    func delete(_ id: LoanID) async throws(DomainError) -> DeletedLoan

    func add(_ draft: PaymentDraft, to shown: PersonLoans) async throws(DomainError) -> [Payment]
    func edit(_ shown: Payment, with changes: PaymentChanges) async throws(DomainError)
    func delete(_ id: PaymentID) async throws(DomainError) -> DeletedPayment

    func undoAdding(_ loan: Loan) async throws(DomainError)
    func undoAdding(_ payments: [Payment]) async throws(DomainError)
    func undoDeleting(_ deleted: DeletedLoan) async throws(DomainError)
    func undoDeleting(_ deleted: DeletedPayment) async throws(DomainError)
}
