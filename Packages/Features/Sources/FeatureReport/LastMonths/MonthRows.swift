import CoreDomain
import CoreUI
import SwiftUI

/// The last Months one under another, when their names do not fit side by side.
struct MonthRows: View {
    let months: [PastMonth]
    /// The colour of the last one, which is the Month shown.
    let shownColor: Color

    var body: some View {
        let bars = MonthBars(months)
        VStack(spacing: 16) {
            ForEach(months.indices, id: \.self) { place in
                let past = months[place]
                let isShown = place == months.count - 1
                VStack(alignment: .leading, spacing: 8) {
                    AmountLine(money: MoneyText(past.spend)) {
                        Text(verbatim: MonthText(past.month).name)
                    }
                    .fontWeight(isShown ? .bold : .regular)
                    ProportionBar(
                        length: bars.heights[place],
                        color: isShown ? shownColor : .secondary,
                        limit: bars.limitLines.first { $0.places.contains(place) }?.height
                    )
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: past.spokenText))
            }
        }
        .padding(.vertical, 8)
    }
}
