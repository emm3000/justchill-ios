import CoreDomain
import CoreUI
import SwiftUI

/// The Months offered, side by side. The one on Inicio is marked.
struct MonthButtons: View {
    let months: [Month]
    let shown: Month
    let today: Day
    let onPick: (Month) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(months, id: \.self) { month in
                        button(for: month)
                    }
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            // The oldest is first, so the Month shown can be far to the right.
            .onAppear { proxy.scrollTo(shown, anchor: .center) }
        }
    }

    private func button(for month: Month) -> some View {
        let isShown = month == shown
        return Button {
            onPick(month)
        } label: {
            Text(verbatim: MonthText(month).short(today: today))
                .fontWeight(isShown ? .semibold : .regular)
                .foregroundStyle(isShown ? AppColor.onAccent : .primary)
                .padding(.horizontal, 16)
                .frame(minWidth: 44, minHeight: 44)
                .background(isShown ? AnyShapeStyle(AppColor.accent) : AnyShapeStyle(.fill.tertiary), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: MonthText(month).withYear))
        .accessibilityAddTraits(isShown ? .isSelected : [])
    }
}
