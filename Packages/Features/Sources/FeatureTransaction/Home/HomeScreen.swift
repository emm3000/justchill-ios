import CoreDomain
import CoreUI
import SwiftUI

public struct HomeScreen: View {
    private static let figureID = "figure"

    @State private var model: HomeModel
    @State private var isChoosingMonth = false
    @State private var dayToScrollTo: Day?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let isCovered: Bool
    private let lastSaved: Movement?
    private let onOpenLimit: () -> Void
    private let onOpenMovement: (MovementID) -> Void
    private let onOpenSearch: () -> Void
    private let onOpenSettings: () -> Void
    private let onOpenRestore: () -> Void

    public init(
        model: HomeModel,
        isCovered: Bool,
        lastSaved: Movement?,
        onOpenLimit: @escaping () -> Void,
        onOpenMovement: @escaping (MovementID) -> Void,
        onOpenSearch: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onOpenRestore: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.isCovered = isCovered
        self.lastSaved = lastSaved
        self.onOpenLimit = onOpenLimit
        self.onOpenMovement = onOpenMovement
        self.onOpenSearch = onOpenSearch
        self.onOpenSettings = onOpenSettings
        self.onOpenRestore = onOpenRestore
    }

    public var body: some View {
        ScrollViewReader { list in
            movementList
                .onChange(of: lastSaved) { _, saved in
                    guard let saved else { return }
                    model.showMonth(of: saved)
                    // With its bottom as the anchor, what is above the figure is on screen too.
                    list.scrollTo(Self.figureID, anchor: .bottom)
                }
                .onChange(of: model.monthsOffered.isEmpty) { _, hasNoChoice in
                    if hasNoChoice { isChoosingMonth = false }
                }
                .sheet(isPresented: $isChoosingMonth) {
                    guard let dayToScrollTo else { return }
                    list.scrollTo(dayToScrollTo, anchor: placeWithHeadingInSight)
                    self.dayToScrollTo = nil
                } content: {
                    MonthChoiceSheet(model: model) { day in
                        dayToScrollTo = day
                        isChoosingMonth = false
                    }
                }
        }
    }

    // The list scrolls to the first row of a day, never to its heading, and `.top` leaves the heading behind the bar.
    // Large rows fill the space over the centre, so there the row goes to the bottom.
    private var placeWithHeadingInSight: UnitPoint {
        dynamicTypeSize.isAccessibilitySize ? .bottom : .center
    }

    private var movementList: some View {
        List {
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(let ledger, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice("No pudimos volver a leer tus movimientos.", onRetry: model.readAgain)
                    }
                }
                contents(of: ledger)
            case .failed:
                CouldNotReadView("No pudimos leer tus movimientos", onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(MonthText(model.month).title(today: model.today))
        .toolbar {
            MonthTitle(
                model.month, today: model.today,
                onChoose: model.monthsOffered.isEmpty ? nil : { isChoosingMonth = true })
            ToolbarItem(placement: .topBarTrailing) {
                Button("Buscar", systemImage: "magnifyingglass", action: onOpenSearch)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Ajustes", systemImage: "gearshape", action: onOpenSettings)
            }
        }
        .task(id: model.readRequest) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
        .onChange(of: isInFront) { _, isInFront in
            if isInFront { model.comeBack() }
        }
    }

    private var isInFront: Bool {
        scenePhase == .active && !isCovered
    }

    @ViewBuilder
    private func contents(of ledger: MonthLedger) -> some View {
        if let answer = ledger.answer(on: model.today) {
            Section {
                MonthFigure(answer: answer, month: ledger.month)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .id(Self.figureID)
                if let line = ledger.line(on: model.today) {
                    MonthLineView(line: line, answer: answer, today: model.today)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            if !answer.totals.isEmpty {
                Section {
                    ForEach(answer.totals, id: \.name) { total in
                        AmountLine(money: total.money) { Text(verbatim: total.name) }
                    }
                }
            }
            if model.offersLimit {
                Section { LimitOfferCard(onSet: onOpenLimit, onDecline: model.declineLimit) }
            }
            if ledger.listed.isEmpty { nothingNoted(in: ledger.month, isClosed: answer.isClosed) }
            ForEach(ledger.listed.days, id: \.day) { day in
                MovementDaySection(day: day, today: model.today, onOpen: onOpenMovement)
            }
        } else {
            nothingNotedEver
        }
    }

    private var nothingNotedEver: some View {
        ContentUnavailableView {
            Label("Todavía no anotas nada", systemImage: "square.and.pencil")
        } description: {
            Text(verbatim: "Empieza con lo último que gastaste. Aquí verás cuánto llevas en el mes y en qué se va.")
        } actions: {
            Button("Traer una copia", action: onOpenRestore)
                .buttonStyle(.bordered)
                // The regular size is less than the 44 points a tap needs.
                .controlSize(.large)
                .neutralTint()
                .accessibilityHint(Text(verbatim: "Buscar una copia en un archivo"))
        }
        .fittingItsRow()
    }

    private func nothingNoted(in month: Month, isClosed: Bool) -> some View {
        let text = EmptyMonthText(month, isClosed: isClosed)
        return ContentUnavailableView(
            text.title, systemImage: "calendar", description: Text(verbatim: text.detail)
        )
        .fittingItsRow()
    }
}

#if DEBUG
import CoreTesting

private struct HomePreview: View {
    var movements = InMemoryMovementRepository()
    var limitOffer = PreviewLedger.declinedLimitOffer
    var failsLater = false
    var lastSaved: Movement?

    @State private var savedAfterOpening: Movement?

    var body: some View {
        NavigationStack {
            HomeScreen(
                model: HomeModel(
                    movements: movements, limitOffer: limitOffer, clock: FixedClock(now: PreviewLedger.december27Noon),
                    timeZone: .gmt),
                isCovered: false,
                lastSaved: savedAfterOpening,
                onOpenLimit: {},
                onOpenMovement: { _ in },
                onOpenSearch: {},
                onOpenSettings: {},
                onOpenRestore: {}
            )
        }
        .task { savedAfterOpening = lastSaved }
        .task {
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            movements.failLedgerReads(with: .storageFailure)
        }
    }
}

#Preview("Spends") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.spends))
}

#Preview("Spends and an Income") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.withIncome))
}

#Preview("Nothing noted ever") {
    HomePreview()
}

#Preview("Nothing this Month") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.onlyMonthBefore))
}

#Preview("Closed Month") {
    HomePreview(
        movements: PreviewLedger.repository(PreviewLedger.withIncome), lastSaved: PreviewLedger.onlyMonthBefore.first)
}

#Preview("Could not be read") {
    HomePreview(movements: PreviewLedger.repository([], ledgerFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.withIncome), failsLater: true)
}

#Preview("Offers a limit") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.spends), limitOffer: PreviewLedger.newLimitOffer())
}

#Preview("Offers a limit, nothing this Month") {
    HomePreview(
        movements: PreviewLedger.repository(PreviewLedger.onlyMonthBefore), limitOffer: PreviewLedger.newLimitOffer())
}

#Preview("Left to spend") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.withIncome, limitCents: 180_000))
}

#Preview("Over the limit") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.spends, limitCents: 20_000))
}

#Preview("Closed Month with a limit") {
    HomePreview(
        movements: PreviewLedger.repository(PreviewLedger.withIncome, limitCents: 8_000),
        lastSaved: PreviewLedger.onlyMonthBefore.first)
}

#Preview("Over the limit, largest text") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.withIncome, limitCents: 20_000))
        .dynamicTypeSize(.accessibility5)
}

#Preview("Largest text") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.withIncome))
        .dynamicTypeSize(.accessibility5)
}

#Preview("Long amounts, largest text") {
    HomePreview(movements: PreviewLedger.repository(PreviewLedger.longAmounts))
        .dynamicTypeSize(.accessibility5)
}

#Preview("Nothing noted ever, largest text") {
    HomePreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
