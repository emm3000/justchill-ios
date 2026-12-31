import CoreDomain
import CoreUI

extension FigureText {
    /// The answer of the page of a Category: "65 % de lo que gastaste. S/ 52.50 más que hace un mes."
    init(of report: CategoryReport, today: Day) {
        let sentences = [
            report.share.map { "\(PercentageText($0).text) de lo que gastaste." },
            report.comparison.map { "\($0.text(for: report.month, isCurrent: report.isCurrent))." },
        ].compactMap(\.self)
        self.init(
            title: "En \(MonthText(report.month).inSentence(today: today))",
            money: MoneyText(report.spend),
            detail: sentences.isEmpty ? nil : sentences.joined(separator: " ")
        )
    }
}
