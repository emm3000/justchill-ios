import CoreDomain

public struct FailingLoanRepository: LoanRepository {
    private let failure: DomainError

    public init(failure: DomainError) {
        self.failure = failure
    }

    public var ledger: any AsyncSequence<LoanLedger, DomainError> {
        FailingSequence<LoanLedger>(failure: failure)
    }

    public func add(_ draft: LoanDraft) async throws(DomainError) -> Loan {
        throw failure
    }

    public func edit(_ shown: Loan, with changes: LoanChanges) async throws(DomainError) {
        throw failure
    }

    public func delete(_ id: LoanID) async throws(DomainError) -> DeletedLoan {
        throw failure
    }

    public func add(_ draft: PaymentDraft, to shown: PersonLoans) async throws(DomainError) -> [Payment] {
        throw failure
    }

    public func edit(_ shown: Payment, with changes: PaymentChanges) async throws(DomainError) {
        throw failure
    }

    public func delete(_ id: PaymentID) async throws(DomainError) -> DeletedPayment {
        throw failure
    }

    public func undoAdding(_ loan: Loan) async throws(DomainError) {
        throw failure
    }

    public func undoAdding(_ payments: [Payment]) async throws(DomainError) {
        throw failure
    }

    public func undoDeleting(_ deleted: DeletedLoan) async throws(DomainError) {
        throw failure
    }

    public func undoDeleting(_ deleted: DeletedPayment) async throws(DomainError) {
        throw failure
    }
}
