import CoreDomain
import CoreUI
import SwiftUI

public struct PersonDebtsScreen: View {
    private static let couldNotRead = "No pudimos leer estas deudas"
    private static let couldNotReadAgain = "No pudimos volver a leer estas deudas."

    @State private var model: PersonDebtsModel
    @State private var isAskingForMoney = false
    @Environment(\.scenePhase) private var scenePhase

    private let onAddPayment: (Person, LoanDirection) -> Void
    private let onOpenLoan: (LoanID) -> Void
    private let onOpenPayment: (PaymentID) -> Void
    private let onRequestCopied: () -> Void

    public init(
        model: PersonDebtsModel,
        onAddPayment: @escaping (Person, LoanDirection) -> Void,
        onOpenLoan: @escaping (LoanID) -> Void,
        onOpenPayment: @escaping (PaymentID) -> Void,
        onRequestCopied: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.onAddPayment = onAddPayment
        self.onOpenLoan = onOpenLoan
        self.onOpenPayment = onOpenPayment
        self.onRequestCopied = onRequestCopied
    }

    public var body: some View {
        List {
            // The title of the system has one line and would cut a long name short.
            Text(verbatim: model.person.name)
                .font(.largeTitle.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(let loansByDirection, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice(Self.couldNotReadAgain, onRetry: model.readAgain)
                    }
                }
                contents(of: loansByDirection)
            case .failed:
                CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(Text(verbatim: model.person.name))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .sheet(isPresented: $isAskingForMoney, content: requestSheet)
        .onChange(of: model.paymentRequest == nil) { _, hasNothingToAsk in
            if hasNothingToAsk { isAskingForMoney = false }
        }
        .onChange(of: model.failedReads, readFailureAloud)
        .task(id: model.readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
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
    private func contents(of loansByDirection: LoansByDirection) -> some View {
        let shown = loansByDirection[model.direction]
        Section {
            FigureView(figure: FigureText(of: shown, in: model.direction, today: model.today))
                .listRowBackground(Color.clear)
            if shown?.balance.open != nil {
                actions
                    .listRowBackground(Color.clear)
            }
        }
        if let other = loansByDirection[model.direction.opposite] {
            Section {
                OtherDirectionRow(
                    text: OtherDirectionText(other, isShownOpen: shown?.balance.open != nil, today: model.today),
                    onShow: model.showOtherDirection
                )
            }
        }
        if let shown {
            Section {
                ForEach(shown.events, id: \.self) { event in
                    LoanEventRow(event: LoanEventText(event, among: shown, today: model.today)) { open(event) }
                }
            } header: {
                Text(verbatim: "Lo que pasó")
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if model.direction == .lent {
                Button {
                    isAskingForMoney = true
                } label: {
                    Text(verbatim: "Pedirle la plata")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .neutralTint()
                .disabled(model.paymentRequest == nil)
            }
            AccentButton(model.direction.addPayment) { onAddPayment(model.person, model.direction) }
        }
    }

    @ViewBuilder
    private func requestSheet() -> some View {
        if let request = model.paymentRequest {
            PaymentRequestSheet(request: request, today: model.today, onCopied: onRequestCopied)
        }
    }

    private func open(_ event: LoanEvent) {
        switch event {
        case .loan(let loan): onOpenLoan(loan.id)
        case .payment(let payment, _): onOpenPayment(payment.id)
        }
    }
}

#if DEBUG
import CoreTesting

private struct PersonDebtsPreview: View {
    var loans = PreviewLoans.repository()
    var name = "Ana Torres"
    var direction = LoanDirection.lent
    var failsLater = false

    var body: some View {
        NavigationStack {
            PersonDebtsScreen(
                model: PersonDebtsModel(
                    person: Person(name: name, key: PersonKey(name)),
                    direction: direction,
                    loans: loans,
                    clock: PreviewLoans.clock,
                    timeZone: .gmt
                ),
                onAddPayment: { _, _ in },
                onOpenLoan: { _ in },
                onOpenPayment: { _ in },
                onRequestCopied: {}
            )
        }
        .task {
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            loans.failLedgerReads(with: .storageFailure)
        }
    }
}

#Preview("Open, and the other direction too") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.everybody))
}

#Preview("Open, with nothing paid") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.rosa), name: "Rosa", direction: .borrowed)
}

#Preview("Paid, and the other direction too") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.juan), name: "Juan")
}

#Preview("No debt left in this direction") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.rosa), name: "Rosa")
}

#Preview("No debt left") {
    PersonDebtsPreview()
}

#Preview("Loading") {
    PersonDebtsPreview(loans: PreviewLoans.repository(withholdsLedger: true))
}

#Preview("Could not be read") {
    PersonDebtsPreview(loans: PreviewLoans.repository(ledgerFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.everybody), failsLater: true)
}

#Preview("Very long name") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.longName), name: PreviewLoans.veryLongName)
}

#Preview("Largest text") {
    PersonDebtsPreview(loans: PreviewLoans.repository(PreviewLoans.everybody))
        .dynamicTypeSize(.accessibility5)
}
#endif
