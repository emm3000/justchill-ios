import CoreDomain
import CoreUI
import SwiftUI

/// "¿Cuándo fue?": today, yesterday or an earlier day. Picking one closes it.
struct DaySheet: View {
    let today: Day
    let pickedDay: Day
    /// Where the date picker opens, and the last date it offers.
    let pickedDate: Date
    let latestDate: Date
    let timeZone: TimeZone
    let onPick: (Day) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row("Hoy", today)
                    row("Ayer", today.previous)
                    NavigationLink {
                        OtherDayPage(date: pickedDate, latestDate: latestDate, timeZone: timeZone) { date in
                            pick(Day(date, in: timeZone))
                        }
                    } label: {
                        Text(verbatim: "Elegir otro día")
                    }
                } header: {
                    QuestionHeader(question: "¿Cuándo fue?")
                }
            }
            .neutralTint()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    private func row(_ name: String, _ day: Day) -> some View {
        Button {
            pick(day)
        } label: {
            HStack {
                Text(verbatim: name)
                    .foregroundStyle(.primary)
                Spacer()
                if day == pickedDay {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(day == pickedDay ? .isSelected : [])
    }

    private func pick(_ day: Day) {
        onPick(day)
        dismiss()
    }
}

/// The system's calendar, with no day after today.
private struct OtherDayPage: View {
    @State var date: Date
    let latestDate: Date
    let timeZone: TimeZone
    let onDone: (Date) -> Void

    var body: some View {
        ScrollView {
            DatePicker(selection: $date, in: ...latestDate, displayedComponents: .date) {
                Text(verbatim: "Día")
            }
            .datePickerStyle(.graphical)
            // The app is in Spanish whatever the phone is, and its days are those of its zone.
            .environment(\.locale, Locale(identifier: "es_PE"))
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .environment(\.timeZone, timeZone)
            .padding(.horizontal)
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Listo") { onDone(date) }
            }
        }
    }
}

#if DEBUG
private struct DaySheetSample: View {
    /// 2026-12-15 and 2026-12-10, at noon in GMT.
    private static let todayNoon = Date(timeIntervalSince1970: 1_797_336_000)
    private static let earlierNoon = Date(timeIntervalSince1970: 1_796_904_000)

    var isEarlierDayPicked = false

    var body: some View {
        let pickedDate = isEarlierDayPicked ? Self.earlierNoon : Self.todayNoon
        DaySheet(
            today: Day(Self.todayNoon, in: .gmt),
            pickedDay: Day(pickedDate, in: .gmt),
            pickedDate: pickedDate,
            latestDate: Self.todayNoon,
            timeZone: .gmt,
            onPick: { _ in }
        )
    }
}

#Preview("Today") {
    DaySheetSample()
}

#Preview("Another day picked") {
    DaySheetSample(isEarlierDayPicked: true)
}

#Preview("Largest text") {
    DaySheetSample()
        .dynamicTypeSize(.accessibility5)
}
#endif
