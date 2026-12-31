import CoreDomain
import CoreUI
import SwiftUI

/// "¿Cuándo fue?": today, yesterday or an earlier day. Picking one closes it.
struct DaySheet: View {
    let today: Day
    let yesterday: Day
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
                    row("Ayer", yesterday)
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
#Preview("Today") {
    let today = Day(Date(timeIntervalSince1970: 1_797_350_400), in: .gmt)
    DaySheet(
        today: today,
        yesterday: Day(Date(timeIntervalSince1970: 1_797_264_000), in: .gmt),
        pickedDay: today,
        pickedDate: Date(timeIntervalSince1970: 1_797_350_400),
        latestDate: Date(timeIntervalSince1970: 1_797_350_400),
        timeZone: .gmt,
        onPick: { _ in }
    )
}
#endif
