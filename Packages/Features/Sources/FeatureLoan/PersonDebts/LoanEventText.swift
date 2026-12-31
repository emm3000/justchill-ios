import CoreDomain
import CoreUI

/// The words of a row of "Lo que pasó".
struct LoanEventText: Equatable {
    let title: String
    let secondLine: String
    let money: MoneyText
    let isMoneyIn: Bool
    /// What VoiceOver says. The words tell a debt from a Payment, so the Amount needs no sign.
    let spokenText: String
    /// What a tap does, as VoiceOver says it.
    let hint: String

    /// `loans` are the ones told with it: with more than one, a Payment names its Loan.
    init(_ event: LoanEvent, among loans: PersonLoans, today: Day) {
        switch event {
        case .loan(let loan): self.init(loan, today: today)
        case .payment(let payment, let loan): self.init(payment, of: loan, among: loans, today: today)
        }
    }

    private init(_ loan: Loan, today: Day) {
        let note = loan.noteOnOneLine
        let given = loan.direction.loanGiven
        let hasInterest = loan.totalDue != loan.principal
        title = note ?? given
        secondLine = ShortDayText(Day(loan.lentAt), today: today).date + (hasInterest ? " · con interés" : "")
        money = MoneyText(loan.totalDue)
        isMoneyIn = loan.direction == .borrowed
        let spokenAmount = note == nil ? money.text : "\(given.lowercased()) \(money.text)"
        spokenText = "\(title), \(secondLine), \(spokenAmount)"
        hint = "Ver la deuda"
    }

    private init(_ payment: Payment, of loan: Loan, among loans: PersonLoans, today: Day) {
        let told = loans.loans.map(\.loan)
        let name = told.count > 1 ? loan.name(among: told).text(today: today) : nil
        let parts = [name, ShortDayText(Day(payment.paidAt), today: today).date].compactMap(\.self)
        title = loan.direction.paymentGiven
        secondLine = parts.joined(separator: " · ")
        money = MoneyText(payment.amount, sign: .negative)
        isMoneyIn = loan.direction == .lent
        spokenText = ([title] + parts + [MoneyText(payment.amount).text]).joined(separator: ", ")
        hint = "Ver el pago"
    }
}
