import CoreUI
import SwiftUI

struct LoanEventRow: View {
    let event: LoanEventText
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            IconRow(symbolName: event.isMoneyIn ? "arrow.down.left" : "arrow.up.right", color: .secondary) {
                TitledAmountRow(title: event.title, line: event.secondLine, money: event.money)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: event.spokenText))
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: event.hint))
    }
}
