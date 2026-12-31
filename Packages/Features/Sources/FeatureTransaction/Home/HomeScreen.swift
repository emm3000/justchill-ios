import CoreDomain
import CoreUI
import SwiftUI

/// Inicio: how a Month is going, and its Movements day by day.
public struct HomeScreen: View {
    private static let figureID = "figure"

    @State private var model: HomeModel
    @State private var isChoosingMonth = false
    /// Where the list goes once the choice of Month is closed.
    @State private var pickedDay: Day?
    @Environment(\.scenePhase) private var scenePhase

    private let isCovered: Bool
    private let lastSaved: Movement?
    private let onOpenMovement: (MovementID) -> Void

    /// `isCovered` is true while something is open over Inicio, such as the pad or a page.
    /// After each save, `lastSaved` takes Inicio to the Month of that Movement, at the top.
    public init(
        model: HomeModel, isCovered: Bool, lastSaved: Movement?, onOpenMovement: @escaping (MovementID) -> Void
    ) {
        _model = State(initialValue: model)
        self.isCovered = isCovered
        self.lastSaved = lastSaved
        self.onOpenMovement = onOpenMovement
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
                    guard let pickedDay else { return }
                    list.scrollTo(pickedDay, anchor: .top)
                    self.pickedDay = nil
                } content: {
                    MonthChoiceSheet(model: model) { day in
                        pickedDay = day
                        isChoosingMonth = false
                    }
                }
        }
    }

    private var movementList: some View {
        List {
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(let ledger, let isOutdated):
                if isOutdated {
                    Section { OutdatedNotice(onRetry: model.readAgain) }
                }
                contents(of: ledger)
            case .failed:
                couldNotRead
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(title)
        .toolbar {
            // The first is there until the list scrolls, and the second after.
            ToolbarItem(placement: .largeTitle) { titleButton.font(.largeTitle.bold()) }
            ToolbarItem(placement: .title) { titleButton.font(.headline) }
        }
        .task(id: model.readRequest) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.updateToday()
            }
        }
        .onChange(of: isInFront) { _, isInFront in
            if isInFront { model.comeBack() }
        }
    }

    private var title: String {
        MonthText(model.month).title(today: model.today)
    }

    @ViewBuilder
    private var titleButton: some View {
        if model.monthsOffered.isEmpty {
            Text(verbatim: title)
                .accessibilityLabel(Text(verbatim: MonthText(model.month).withYear))
        } else {
            Button {
                isChoosingMonth = true
            } label: {
                HStack(spacing: 4) {
                    Text(verbatim: title)
                    Image(systemName: "chevron.down")
                        .imageScale(.small)
                        .foregroundStyle(.secondary)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: MonthText(model.month).withYear))
            .accessibilityHint(Text(verbatim: "Cambiar de mes"))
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
                    .id(Self.figureID)
            }
            if let income = answer.income {
                Section {
                    AmountLine(money: MoneyText(income.total, sign: .positive)) { Text(verbatim: "Entró") }
                    AmountLine(money: MoneyText(income.net)) { Text(verbatim: "Diferencia") }
                }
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
        ContentUnavailableView(
            "Todavía no anotas nada",
            systemImage: "square.and.pencil",
            description: Text(
                verbatim: "Empieza con lo último que gastaste. Aquí verás cuánto llevas en el mes y en qué se va.")
        )
        .fittingItsRow()
    }

    private func nothingNoted(in month: Month, isClosed: Bool) -> some View {
        let text = EmptyMonthText(month, isClosed: isClosed)
        return ContentUnavailableView(
            text.title, systemImage: "calendar", description: Text(verbatim: text.detail)
        )
        .fittingItsRow()
    }

    private var couldNotRead: some View {
        ContentUnavailableView {
            Label("No pudimos leer tus movimientos", systemImage: "exclamationmark.triangle")
        } description: {
            Text(verbatim: "Prueba otra vez. Si sigue igual, cierra la app y vuelve a abrirla.")
        } actions: {
            RetryButton(onRetry: model.readAgain)
        }
        .fittingItsRow()
    }
}

extension View {
    /// In a row the message scrolls when the text is large. Without a fixed height the row cuts it off.
    fileprivate func fittingItsRow() -> some View {
        fixedSize(horizontal: false, vertical: true)
            .listRowBackground(Color.clear)
    }
}

#if DEBUG
import CoreTesting

private struct HomePreview: View {
    var movements = InMemoryMovementRepository()
    /// Reads well first, and fails a second later.
    var failsLater = false
    /// The Month of the last save is the one shown.
    var lastSaved: Movement?

    @State private var savedAfterOpening: Movement?

    var body: some View {
        NavigationStack {
            HomeScreen(
                model: HomeModel(movements: movements, clock: FixedClock(now: PreviewLedger.noon), timeZone: .gmt),
                isCovered: false,
                lastSaved: savedAfterOpening,
                onOpenMovement: { _ in }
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
