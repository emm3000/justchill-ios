import CoreDomain
import CoreUI
import SwiftUI

/// One day of the Month: its name, what was spent, and its Movements.
struct MovementDaySection: View {
    let day: MovementDay
    let today: Day

    var body: some View {
        Section {
            ForEach(day.movements, id: \.movement.id) { listed in
                MovementRow(listed: listed)
            }
        } header: {
            AmountLine(money: day.spend.map { MoneyText($0) }) {
                Text(verbatim: DayText(day.day, today: today).text)
            }
            .accessibilityAddTraits(.isHeader)
        }
    }
}
