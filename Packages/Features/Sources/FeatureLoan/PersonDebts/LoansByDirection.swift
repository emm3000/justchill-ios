import CoreDomain

/// Every live Loan with one Person, each direction apart.
struct LoansByDirection: Equatable {
    private let lent: PersonLoans?
    private let borrowed: PersonLoans?

    init(with key: PersonKey, in ledger: LoanLedger) {
        lent = ledger.loans(with: key, .lent)
        borrowed = ledger.loans(with: key, .borrowed)
    }

    var isEmpty: Bool {
        lent == nil && borrowed == nil
    }

    /// Nil when no Loan is left in this direction.
    subscript(direction: LoanDirection) -> PersonLoans? {
        switch direction {
        case .lent: lent
        case .borrowed: borrowed
        }
    }
}
