import CoreDomain
import CoreUI
import SwiftUI

/// One Movement in a day's list. Its words are in `ListedMovement+RowText.swift`.
struct MovementRow: View {
    let listed: ListedMovement

    var body: some View {
        IconRow(symbolName: look.symbolName, color: look.color) {
            TitledAmountRow(title: listed.title, line: listed.secondLine, money: listed.money)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: listed.spokenText))
    }

    private var look: CategoryLook {
        listed.category.flatMap { CategoryLook(iconID: $0.iconID, colorID: $0.colorID) } ?? .noCategory
    }
}
