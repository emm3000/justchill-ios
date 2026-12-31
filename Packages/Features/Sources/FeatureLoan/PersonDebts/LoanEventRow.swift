import CoreUI
import SwiftUI

/// A debt or a Payment in "Lo que pasó". Its words are in `LoanEventText.swift`.
struct LoanEventRow: View {
    let event: LoanEventText

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text, an icon beside the title would leave too little width for a word.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    var body: some View {
        layout {
            Image(systemName: event.isMoneyIn ? "arrow.down.left" : "arrow.up.right")
                .foregroundStyle(.secondary)
            TitledAmountRow(title: event.title, line: event.secondLine, money: event.money)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: event.spokenText))
    }
}
