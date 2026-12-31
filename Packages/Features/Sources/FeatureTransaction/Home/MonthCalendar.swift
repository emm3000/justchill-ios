import CoreDomain
import CoreUI
import SwiftUI

/// The days of a Month with what was spent under each one. A tap on a day with a Movement goes to it.
/// The system's calendar cannot say what was spent on a day with VoiceOver, and it cuts the text under a day.
struct MonthCalendar: View {
    private static let weekdays = ["L", "M", "M", "J", "V", "S", "D"]

    let month: Month
    /// The days with a Movement.
    let notedDays: [MovementDay]
    let today: Day
    let onPick: (Day) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Seven columns leave no room for large text, so there each day is a row.
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 0) {
                ForEach(month.weeks.joined().compactMap { $0 }, id: \.self) { day in
                    button(for: day) { CalendarRowFace(day: $0) }
                }
            }
        } else {
            Grid(horizontalSpacing: 0, verticalSpacing: 4) {
                weekdayNames
                ForEach(month.weeks, id: \.self) { week in
                    GridRow {
                        ForEach(week.indices, id: \.self) { place in
                            if let day = week[place] {
                                button(for: day) { CalendarCellFace(day: $0) }
                            } else {
                                Color.clear
                                    .gridCellUnsizedAxes(.vertical)
                            }
                        }
                    }
                }
            }
        }
    }

    /// Each day says its own weekday, so VoiceOver skips these.
    private var weekdayNames: some View {
        GridRow {
            ForEach(Self.weekdays.indices, id: \.self) { index in
                Text(verbatim: Self.weekdays[index])
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private func button(for day: Day, @ViewBuilder face: (CalendarDay) -> some View) -> some View {
        let calendarDay = CalendarDay(day: day, noted: notedDays.first { $0.day == day }, today: today)
        return Button {
            onPick(day)
        } label: {
            face(calendarDay)
        }
        .buttonStyle(.plain)
        .disabled(!calendarDay.canBeOpened)
        .accessibilityLabel(Text(verbatim: calendarDay.spokenText))
        .accessibilityHint(Text(verbatim: calendarDay.canBeOpened ? "Ir a este día" : ""))
    }
}

/// A day in one of the seven columns: its number, over what was spent.
private struct CalendarCellFace: View {
    let day: CalendarDay

    @ScaledMetric private var ringSize: CGFloat = 32

    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: "\(day.day.number)")
                .fontWeight(day.day == day.today ? .bold : .regular)
                .frame(width: ringSize, height: ringSize)
                .overlay {
                    if day.day == day.today { Circle().strokeBorder(.primary) }
                }
            // A space keeps the number of a day with no Amount in line with the others.
            Text(verbatim: day.shortSpend ?? " ")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(.rect)
    }
}

/// A day with large text: its name, over what was spent.
private struct CalendarRowFace: View {
    let day: CalendarDay

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: DayText(day.day, today: day.today).text)
            if let shortSpend = day.shortSpend {
                Text(verbatim: shortSpend)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.rect)
    }
}

#if DEBUG
private struct MonthCalendarSample: View {
    var movements: [Movement] = PreviewLedger.withIncome

    var body: some View {
        ScrollView {
            MonthCalendar(
                month: PreviewLedger.today.month,
                notedDays: PreviewLedger.days(of: movements),
                today: PreviewLedger.today,
                onPick: { _ in }
            )
            .padding()
        }
    }
}

#Preview("With data") {
    MonthCalendarSample()
}

#Preview("With nothing") {
    MonthCalendarSample(movements: [])
}

#Preview("Long amounts, last size with columns") {
    MonthCalendarSample(movements: PreviewLedger.longAmounts)
        .dynamicTypeSize(.xxxLarge)
}

#Preview("Largest text") {
    MonthCalendarSample()
        .dynamicTypeSize(.accessibility5)
}
#endif
