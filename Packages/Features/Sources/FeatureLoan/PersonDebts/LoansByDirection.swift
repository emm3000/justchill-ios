import CoreDomain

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

    subscript(direction: LoanDirection) -> PersonLoans? {
        switch direction {
        case .lent: lent
        case .borrowed: borrowed
        }
    }
}
