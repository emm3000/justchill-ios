import CoreDomain
import CoreUI
import SwiftUI

/// Deudas: who owes the user, whom the user owes, and who has already paid.
public struct DebtsScreen: View {
    private static let couldNotRead = "No pudimos leer tus deudas"
    private static let couldNotReadAgain = "No pudimos volver a leer tus deudas."

    @State private var model: DebtsModel
    @Environment(\.scenePhase) private var scenePhase

    private let onOpenPerson: (Person, LoanDirection) -> Void
    private let onAddLoan: () -> Void

    public init(
        model: DebtsModel,
        onOpenPerson: @escaping (Person, LoanDirection) -> Void,
        onAddLoan: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.onOpenPerson = onOpenPerson
        self.onAddLoan = onAddLoan
    }

    public var body: some View {
        List {
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(let ledger, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice(Self.couldNotReadAgain, onRetry: model.readAgain)
                    }
                }
                if ledger.loans.isEmpty {
                    noDebts
                } else {
                    contents(of: ledger)
                }
            case .failed:
                CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(Text(verbatim: "Deudas"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Anotar una deuda", systemImage: "plus", action: onAddLoan)
            }
        }
        .onChange(of: model.failedReads, readFailureAloud)
        .task(id: model.readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
        // Coming back from a page or from another tab.
        .onAppear(perform: model.comeBack)
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { model.comeBack() }
        }
    }

    private func readFailureAloud() {
        let isOutdated = model.phase != .failed
        AccessibilityNotification.Announcement(
            isOutdated ? "Puede que falte lo último. \(Self.couldNotReadAgain)" : Self.couldNotRead
        ).post()
    }

    @ViewBuilder
    private func contents(of ledger: LoanLedger) -> some View {
        Section {
            FigureView(figure: FigureText(totalsOf: ledger))
                .listRowBackground(Color.clear)
        }
        ForEach(LoanDirection.allCases, id: \.self) { direction in
            let people = ledger.people(owing: direction)
            PeopleSection(
                title: direction.everybodyOwes,
                count: people.count == 1 ? "1 persona" : "\(people.count) personas",
                people: people,
                today: model.today,
                onOpen: onOpenPerson
            )
        }
        PeopleSection(title: "Al día", people: ledger.settledPeople, today: model.today, onOpen: onOpenPerson)
    }

    private var noDebts: some View {
        ContentUnavailableView(
            "Cuentas claras",
            systemImage: "person.2",
            description: Text(
                verbatim: """
                    Nadie te debe y no debes nada. Si prestas o te prestan, anótalo aquí. \
                    Si pagaste por todos, abre ese gasto y repártelo.
                    """)
        )
        .fittingItsRow()
    }
}

#if DEBUG
import CoreTesting

private struct DebtsPreview: View {
    var loans = PreviewLoans.repository()
    /// Reads well first, and fails a second later.
    var failsLater = false

    var body: some View {
        NavigationStack {
            DebtsScreen(
                model: DebtsModel(loans: loans, clock: PreviewLoans.clock, timeZone: .gmt),
                onOpenPerson: { _, _ in },
                onAddLoan: {}
            )
        }
        .task {
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            loans.failLedgerReads(with: .storageFailure)
        }
    }
}

#Preview("Both directions, and people already paid") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.everybody))
}

#Preview("Only what they owe") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.ana))
}

#Preview("Only what the user owes") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.rosa))
}

#Preview("Everything paid") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.juan))
}

#Preview("No debts") {
    DebtsPreview()
}

#Preview("Loading") {
    DebtsPreview(loans: PreviewLoans.repository(withholdsLedger: true))
}

#Preview("Could not be read") {
    DebtsPreview(loans: PreviewLoans.repository(ledgerFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.everybody), failsLater: true)
}

#Preview("Very long name") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.longName))
}

#Preview("Largest text") {
    DebtsPreview(loans: PreviewLoans.repository(PreviewLoans.everybody + PreviewLoans.longName))
        .dynamicTypeSize(.accessibility5)
}

#Preview("No debts, largest text") {
    DebtsPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
