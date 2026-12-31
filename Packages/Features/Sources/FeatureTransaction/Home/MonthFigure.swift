import CoreDomain
import CoreUI
import SwiftUI

/// The answer of Inicio: what was spent, and one sentence about it.
struct MonthFigure: View {
    let answer: MonthAnswer
    let month: Month

    var body: some View {
        FigureView(
            figure: FigureText(
                title: label,
                money: MoneyText(answer.spend),
                detail: answer.sentence.text(in: month, isClosed: answer.isClosed)
            ))
    }

    var label: String {
        MonthText(month).spendLabel(isCurrent: !answer.isClosed)
    }
}
