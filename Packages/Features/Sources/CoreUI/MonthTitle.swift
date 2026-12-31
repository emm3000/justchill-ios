import CoreDomain
import SwiftUI

public struct MonthTitle: ToolbarContent {
    private let month: Month
    private let today: Day
    private let onChoose: (() -> Void)?

    public init(_ month: Month, today: Day, onChoose: (() -> Void)?) {
        self.month = month
        self.today = today
        self.onChoose = onChoose
    }

    public var body: some ToolbarContent {
        // Under a large title the system shows this one too, so its screen has to ask for the inline mode.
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
