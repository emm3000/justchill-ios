import CoreDomain
import CoreUI

/// What the app says after a debt or a Payment is saved: "Guardaste S/ 50.00 que le prestaste a Ana Torres".
public struct SavedLoanText: Equatable, Sendable {
    public let text: String

    /// It says the Principal, with no Interest.
    public init(_ loan: Loan) {
        text = "Guardaste \(MoneyText(loan.principal).text) \(loan.direction.loanGiven(with: loan.person))"
    }

    /// `payments` are those of one save, told together.
    public init(_ payments: [Payment], with person: Person, _ direction: LoanDirection) {
        text = "Guardaste \(MoneyText(payments.total).text) \(direction.paymentGiven(with: person))"
    }
}
