import CoreDomain
import CoreUI
import SwiftUI

/// "Entró" and "Salió", each with its bar, and what a closed Month says of both.
struct IncomeAndSpendSection: View {
    let income: MonthIncome
    let spend: Amount
    let closing: ClosingSentence?

    var body: some View {
        Section {
            row("Entró", MoneyText(income.total, sign: .positive), length: income.total.barLength(outOf: larger))
            row("Salió", MoneyText(spend), length: spend.barLength(outOf: larger))
            if let closing {
                Text(verbatim: closing.text)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var larger: Amount {
        max(income.total, spend)
    }

    private func row(_ name: String, _ money: MoneyText, length: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            AmountLine(money: money) { Text(verbatim: name) }
            ProportionBar(length: length, color: money.sign == .positive ? AppColor.income : .secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
