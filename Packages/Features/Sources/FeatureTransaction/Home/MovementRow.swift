import CoreDomain
import CoreUI
import SwiftUI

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
        CategoryLook(of: listed.category)
    }
}
