import CoreDomain

enum Pad: Hashable, Identifiable {
    case movement(undone: Movement?)
    case newLoan(undone: Loan?)
    case newPayment(Person, LoanDirection, undone: [Payment])

    var id: Self { self }
}
