import CoreDomain
import CoreUI
import SwiftUI

struct MonthFigure: View {
    let answer: MonthAnswer
    let month: Month

    var body: some View {
        FigureView(figure: figure)
    }

    var figure: FigureText {
        let detail = answer.sentence.text(in: month, spend: answer.spend, isClosed: answer.isClosed)
        return switch answer.leftToSpend {
        case nil:
            FigureText(
                title: MonthText(month).spendLabel(isCurrent: !answer.isClosed),
                money: MoneyText(answer.spend),
                detail: detail)
        case .left(let left):
            FigureText(title: "Te quedan", money: MoneyText(left), detail: detail)
        case .over(let over):
            FigureText(title: "Te pasaste", money: MoneyText(over), detail: detail, needsAttention: true)
        }
    }
}
