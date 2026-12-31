import CoreUI
import SwiftUI

/// A debt or a Payment in "Lo que pasó". Its words are in `LoanEventText.swift`.
struct LoanEventRow: View {
    let event: LoanEventText

    var body: some View {
        IconRow(symbolName: event.isMoneyIn ? "arrow.down.left" : "arrow.up.right", color: .secondary) {
            TitledAmountRow(title: event.title, line: event.secondLine, money: event.money)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: event.spokenText))
    }
}
