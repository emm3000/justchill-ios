import CoreDomain
import CoreUI
import SwiftUI

struct MonthChoiceSheet: View {
    let model: HomeModel
    let onPickDay: (Day) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    monthPicker
                    calendarPlace
                        .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle(MonthText(model.month).withYear)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    private var monthPicker: some View {
        // A `Picker` with the `.menu` style stays under the 44 points a tap needs, whatever its control size.
        Menu {
            Picker("Mes", selection: Binding(get: { model.month }, set: { model.show($0) })) {
                ForEach(model.monthsOffered, id: \.self) { month in
                    Text(verbatim: MonthText(month).short(today: model.today))
                        .accessibilityLabel(Text(verbatim: MonthText(month).withYear))
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: MonthText(model.month).short(today: model.today))
                Image(systemName: "chevron.up.chevron.down")
                    .imageScale(.small)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .neutralTint()
        .accessibilityLabel(Text(verbatim: "Mes"))
        .accessibilityValue(Text(verbatim: MonthText(model.month).withYear))
    }

    @ViewBuilder
    private var calendarPlace: some View {
        switch model.phase {
        case .loading:
            WaitIndicator()
        case .loaded(let ledger, _):
            VStack(spacing: 16) {
                MonthCalendar(
                    month: ledger.month, notedDays: ledger.listed.days, today: model.today, onPick: onPickDay)
                Text(verbatim: textUnderCalendar(of: ledger))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .failed:
            ContentUnavailableView {
                Label("No pudimos leer este mes", systemImage: "exclamationmark.triangle")
            } actions: {
                RetryButton(onRetry: model.readAgain)
            }
        }
    }

    private func textUnderCalendar(of ledger: MonthLedger) -> String {
        guard ledger.listed.isEmpty else {
            return "Debajo de cada día, lo que gastaste. Toca uno para ir a él."
        }
        return EmptyMonthText(ledger.month, isClosed: ledger.month.isClosed(on: model.today)).title
    }
}

#if DEBUG
import CoreTesting

private struct MonthChoicePreview: View {
    var monthsBack = 0
    var failsToRead = false

    @State private var movements = PreviewLedger.repository(PreviewLedger.withIncome)
    @State private var model: HomeModel?

    var body: some View {
        VStack {
            if let model {
                MonthChoiceSheet(model: model, onPickDay: { _ in })
                    .task(id: model.readRequest) { await model.observe() }
            }
        }
        .task { await openChoice() }
    }

    private func openChoice() async {
        let model = HomeModel(
            movements: movements, limitOffer: PreviewLedger.declinedLimitOffer,
            clock: FixedClock(now: PreviewLedger.december27Noon), timeZone: .gmt)
        self.model = model
        while model.monthsOffered.isEmpty, !Task.isCancelled { await Task.yield() }
        // The Months offered come from a first read, so that one works.
        if failsToRead { movements.failNextLedgerReads(with: .storageFailure) }
        model.show((0..<monthsBack).reduce(model.month) { month, _ in month.previous })
    }
}

#Preview("Current Month") {
    MonthChoicePreview()
}

#Preview("Closed Month") {
    MonthChoicePreview(monthsBack: 1)
}

#Preview("Closed Month with nothing") {
    MonthChoicePreview(monthsBack: 2)
}

#Preview("Could not be read") {
    MonthChoicePreview(monthsBack: 1, failsToRead: true)
}

#Preview("Largest text") {
    MonthChoicePreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
