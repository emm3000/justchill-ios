import CoreDomain
import CoreUI
import SwiftUI

/// Inicio: how the current Month is going, and its Movements day by day.
public struct HomeScreen: View {
    @State private var model: HomeModel
    @Environment(\.scenePhase) private var scenePhase

    private let isCovered: Bool

    /// `isCovered` is true while something is open over Inicio, such as the pad.
    public init(model: HomeModel, isCovered: Bool) {
        _model = State(initialValue: model)
        self.isCovered = isCovered
    }

    public var body: some View {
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
        .navigationTitle(MonthText(model.month).title)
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

    private var isInFront: Bool {
        scenePhase == .active && !isCovered
    }

    @ViewBuilder
    private func contents(of ledger: MonthLedger) -> some View {
        if let answer = ledger.answer(on: model.today) {
            Section {
                MonthFigure(answer: answer, month: ledger.month)
                    .listRowBackground(Color.clear)
            }
            if let income = answer.income {
                Section {
                    AmountLine(money: MoneyText(income.total, sign: .positive)) { Text(verbatim: "Entró") }
                    AmountLine(money: MoneyText(income.net)) { Text(verbatim: "Diferencia") }
                }
            }
            if ledger.listed.isEmpty { nothingThisMonth }
            ForEach(ledger.listed.days, id: \.day) { day in
                MovementDaySection(day: day, today: model.today)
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

    private var nothingThisMonth: some View {
        ContentUnavailableView(
            "Aún no hay nada en \(MonthText(model.month).inSentence)",
            systemImage: "calendar",
            description: Text(verbatim: "Lo que anotes este mes aparecerá aquí, día por día.")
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

    var body: some View {
        NavigationStack {
            HomeScreen(
                model: HomeModel(movements: movements, clock: FixedClock(now: PreviewLedger.noon), zone: .gmt),
                isCovered: false
            )
        }
        .task {
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            movements.failLedgerReads(with: .storageFailure)
        }
    }
}

private enum PreviewLedger {
    /// Sunday 27 December 2026.
    static let noon = Date(timeIntervalSince1970: 1_798_372_800)

    static let food = CoreDomain.Category(
        id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend, createdAt: noon)
    static let salary = CoreDomain.Category(
        id: CategoryID("salary"), name: "Sueldo", iconID: "salary", colorID: "green", type: .income, createdAt: noon)

    static let spends = [
        movement("Almuerzo", cents: 1_800, daysAgo: 0, in: food),
        movement("", cents: 1_250, daysAgo: 0, in: nil),
        movement("", cents: 4_200, daysAgo: 1, in: food),
        movement("Regalo para la abuela y su torta de cumpleaños", cents: 15_000, daysAgo: 2, in: nil),
        movement("Mercado", cents: 9_000, daysAgo: 40, in: food),
    ]
    static let withIncome = spends + [movement("", .income, cents: 320_000, daysAgo: 1, in: salary)]
    static let longAmounts = [
        movement("Departamento", cents: 999_999_999, daysAgo: 0, in: food),
        movement("", .income, cents: 999_999_999, daysAgo: 1, in: salary),
    ]
    static let onlyMonthBefore = [movement("Mercado", cents: 9_000, daysAgo: 40, in: food)]

    static func repository(_ movements: [Movement], ledgerFailure: DomainError? = nil) -> InMemoryMovementRepository {
        InMemoryMovementRepository(
            movements: movements,
            categories: [food, salary],
            accounts: [Account(id: AccountID("cash"), name: "Efectivo", type: .cash)],
            ledgerFailure: ledgerFailure
        )
    }

    private static func movement(
        _ note: String, _ type: MovementType = .spend, cents: Int64, daysAgo: Double, in category: CoreDomain.Category?
    ) -> Movement {
        Movement(
            id: MovementID("\(note) \(cents) \(daysAgo)"),
            type: type,
            amount: (try? Amount(cents: cents)) ?? .zero,
            description: note,
            occurredAt: OccurredAt(noon.addingTimeInterval(-daysAgo * 86_400), in: .gmt),
            accountID: AccountID("cash"),
            categoryID: category?.id
        )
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
