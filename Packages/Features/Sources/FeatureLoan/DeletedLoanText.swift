import CoreDomain
import CoreUI

/// What the app says after a debt or a Payment is deleted: "Borraste Entradas al concierto, S/ 180.00, y su pago".
public struct DeletedLoanText: Equatable, Sendable {
    public let text: String

    /// It says the Total due, and the Payments that were deleted with it.
    init(_ deleted: DeletedLoan, today: Day) {
        let loan = deleted.loan.loan
        let payments =
            switch deleted.loan.payments.count {
            case 0: ""
            case 1: ", y su pago"
            case let count: ", y sus \(count) pagos"
            }
        text = "Borraste \(loan.name.textInSentence(today: today)), \(MoneyText(loan.totalDue).text)\(payments)"
    }

    init(_ deleted: DeletedPayment, today: Day) {
        let amount = MoneyText(deleted.payment.amount).text
        text = "Borraste el pago de \(amount) de \(deleted.loan.name.textInSentence(today: today))"
    }
}
