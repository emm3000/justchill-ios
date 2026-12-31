import CoreUI
import SwiftUI

/// Leads to the other direction of a Person. Its words are in `OtherDirectionText.swift`.
struct OtherDirectionRow: View {
    let text: OtherDirectionText
    let onShow: () -> Void

    var body: some View {
        Button(action: onShow) {
            TitledAmountRow(title: text.title, line: text.line, money: text.money)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: text.spokenText))
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: "Ver esas deudas"))
    }
}
