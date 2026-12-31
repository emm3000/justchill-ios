import CoreDomain
import CoreUI
import SwiftUI

/// The answer of Inicio: what was spent, and one sentence about it.
struct MonthFigure: View {
    let answer: MonthAnswer
    let month: Month

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: label)
                .foregroundStyle(.secondary)
            Text(verbatim: spend.text)
                .font(.largeTitle.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .accessibilityLabel(Text(verbatim: spend.spokenText))
            if let sentence = answer.sentence.text(in: month, isClosed: answer.isClosed) {
                Text(verbatim: sentence)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    var label: String {
        answer.isClosed ? "Gastaste en \(MonthText(month).inSentence)" : "Gastaste"
    }

    private var spend: MoneyText {
        MoneyText(answer.spend)
    }
}
