import CoreDomain
import SwiftUI

/// The name of the Month as the title of a place, which opens the choice of Month.
public struct MonthTitle: ToolbarContent {
    private let month: Month
    private let today: Day
    private let onChoose: (() -> Void)?

    /// With no `onChoose` there is nothing to choose, and the title is only text.
    public init(_ month: Month, today: Day, onChoose: (() -> Void)?) {
        self.month = month
        self.today = today
        self.onChoose = onChoose
    }

    public var body: some ToolbarContent {
        // The first is there until the list scrolls, and the second after.
        ToolbarItem(placement: .largeTitle) { title.font(.largeTitle.bold()) }
        ToolbarItem(placement: .title) { title.font(.headline) }
    }

    private var name: String {
        MonthText(month).title(today: today)
    }

    @ViewBuilder
    private var title: some View {
        if let onChoose {
            Button(action: onChoose) {
                HStack(spacing: 4) {
                    Text(verbatim: name)
                    Image(systemName: "chevron.down")
                        .imageScale(.small)
                        .foregroundStyle(.secondary)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: MonthText(month).withYear))
            .accessibilityHint(Text(verbatim: "Cambiar de mes"))
        } else {
            Text(verbatim: name)
                .accessibilityLabel(Text(verbatim: MonthText(month).withYear))
        }
    }
}
