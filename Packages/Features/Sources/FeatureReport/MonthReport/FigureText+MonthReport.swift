import CoreDomain
import CoreUI

extension FigureText {
    /// The answer of Resumen.
    init(of report: MonthReport) {
        self.init(
            title: MonthText(report.month).spendLabel(isCurrent: report.isCurrent),
            money: MoneyText(report.spend),
            detail: report.comparison?.text(for: report.month, isCurrent: report.isCurrent)
        )
    }
}
