import CoreDomain
import CoreUI

public struct SavedLoanText: Equatable, Sendable {
    public let text: String

    public init(_ loan: Loan) {
        text = "Guardaste \(MoneyText(loan.principal).text) \(loan.direction.loanGiven(with: loan.person))"
    }

    public init(_ payments: [Payment], with person: Person, _ direction: LoanDirection) {
        text = "Guardaste \(MoneyText(payments.total).text) \(direction.paymentGiven(with: person))"
    }
}
