import CoreDomain
import CoreUI
import SwiftUI

/// "Todo" and "La mitad", which fill in the Amount. With nothing left to pay they are not shown.
struct PaymentShortcuts: View {
    let loans: PersonLoans
    let onAll: () -> Void
    let onHalf: () -> Void

    var body: some View {
        if let left = loans.balance.open, let half = loans.half {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons(left: left, half: half) }
                VStack(spacing: 8) { buttons(left: left, half: half) }
            }
            .buttonStyle(.bordered)
            // The regular size is less than the 44 points a tap needs.
            .controlSize(.large)
            .neutralTint()
        }
    }

    @ViewBuilder
    private func buttons(left: Amount, half: Amount) -> some View {
        Button(action: onAll) {
            Text(verbatim: "Todo, \(MoneyText(left).text)")
        }
        Button(action: onHalf) {
            Text(verbatim: "La mitad")
        }
        .accessibilityLabel(Text(verbatim: "La mitad, \(MoneyText(half).text)"))
    }
}

#if DEBUG
import CoreTesting

private struct PaymentShortcutsSample: View {
    var body: some View {
        if let ana = LoanLedger(PreviewLoans.ana).people(owing: .lent).first {
            PaymentShortcuts(loans: ana, onAll: {}, onHalf: {})
        }
    }
}

#Preview("Usual text") {
    PaymentShortcutsSample()
}

#Preview("Largest text") {
    PaymentShortcutsSample()
        .dynamicTypeSize(.accessibility5)
}
#endif
