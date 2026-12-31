import CoreDomain
import CoreUI
import SwiftUI

/// The answer of Inicio: what was spent, and one sentence about it.
struct MonthFigure: View {
    let answer: MonthAnswer
    let month: Month

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: "Gastaste")
                .foregroundStyle(.secondary)
            Text(verbatim: spend.text)
                .font(.largeTitle.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .accessibilityLabel(Text(verbatim: spend.spokenText))
            if let sentence = answer.sentence.text(in: month) {
                Text(verbatim: sentence)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var spend: MoneyText {
        MoneyText(answer.spend)
    }
}
