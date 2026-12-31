import CoreDomain
import CoreUI

extension FigureText {
    /// What is left with a Person in this direction. `loans` is nil when no Loan is left in it.
    init(of loans: PersonLoans?, in direction: LoanDirection, today: Day) {
        guard let loans else {
            self.init(title: direction.nothingOwed, money: nil, detail: "Ya no hay deudas anotadas aquí.")
            return
        }
        guard let left = loans.balance.open else {
            self.init(title: direction.finishedPaying, money: nil, detail: Self.ending(of: loans, today: today))
            return
        }
        let progress = loans.progress.map {
            "\(direction.paidSoFar) \(MoneyText($0.paid).text) de \(MoneyText($0.total).text)"
        }
        self.init(
            title: direction.personOwes, money: MoneyText(left), detail: progress ?? loans.dateLine(today: today))
    }

    private static func ending(of loans: PersonLoans, today: Day) -> String? {
        loans.finishedAt.map {
            "\(DayText(Day($0), today: today).startingLine). Fueron \(MoneyText(loans.totalDue).text) en total."
        }
    }
}
