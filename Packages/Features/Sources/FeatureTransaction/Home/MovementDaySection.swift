import CoreDomain
import CoreUI
import SwiftUI

struct MovementDaySection: View {
    struct HeadingID: Hashable {
        let day: Day
    }

    let day: MovementDay
    let today: Day
    let onOpen: (MovementID) -> Void

    var body: some View {
        // A row and not the header of its section: a list scrolls to a row, and leaves the header behind the bar.
        Section {
            AmountLine(money: day.spend.map { MoneyText($0) }) {
                Text(verbatim: DayText(day.day, today: today).text)
            }
            .font(.headline)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
            .listRowBackground(Color.clear)
            .id(HeadingID(day: day.day))
        }
        .listSectionSpacing(0)
        Section {
            ForEach(day.movements, id: \.movement.id) { listed in
                Button {
                    onOpen(listed.movement.id)
                } label: {
                    MovementRow(listed: listed)
                }
                .neutralTint()
                .accessibilityHint(Text(verbatim: "Ver el movimiento"))
            }
        }
    }
}
