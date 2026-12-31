import CoreDomain
import CoreUI
import SwiftUI

/// What was found in one Month: its title, its total and its Movements.
struct FoundMonthSection: View {
    let month: FoundMonth
    let filter: MovementFilter
    let today: Day
    let onOpen: (MovementID) -> Void

    var body: some View {
        Section {
            ForEach(month.movements, id: \.movement.id, content: row)
        } header: {
            AmountLine(money: month.money) {
                Text(verbatim: month.title(today: today))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: month.spokenText(today: today)))
            .accessibilityAddTraits(.isHeader)
        }
    }

    private func row(of listed: ListedMovement) -> some View {
        let look = CategoryLook(of: listed.category)
        return Button {
            onOpen(listed.movement.id)
        } label: {
            IconRow(symbolName: look.symbolName, color: look.color) {
                TitledAmountRow(
                    title: listed.title, line: listed.foundLine(by: filter, today: today), money: listed.money)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: listed.spokenFoundText(by: filter, today: today)))
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: "Ver el movimiento"))
    }
}
