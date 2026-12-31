import CoreDomain
import CoreUI
import FeatureLoan
import FeatureTransaction
import SwiftUI

/// The places of the app, one tab each, with the pad and the messages that go over any of them.
/// Every tab keeps where it was while another is on screen.
struct RootView: View {
    private enum Place {
        case home, report, debts
    }

    let container: AppContainer

    @State private var place = Place.home
    @State private var messages: MessageModel
    @State private var openPad: Pad?
    @State private var lastSaved: Movement?

    /// The pad opens by itself when the app closed with it open.
    init(container: AppContainer) {
        self.container = container
        _messages = State(initialValue: container.makeMessageModel())
        _openPad = State(initialValue: container.unsavedStore.isEmpty ? nil : .movement(undone: nil))
    }

    var body: some View {
        TabView(selection: $place) {
            Tab("Inicio", systemImage: "house", value: Place.home) {
                HomeTab(
                    container: container,
                    messages: messages,
                    isCovered: isPadOpen || place != .home,
                    lastSaved: lastSaved,
                    onOpenPad: { openPad = $0 }
                )
            }
            Tab("Resumen", systemImage: "chart.bar", value: Place.report) {
                ReportTab(container: container, messages: messages, onOpenPad: { openPad = $0 })
            }
            Tab("Deudas", systemImage: "person.2", value: Place.debts) {
                DebtsTab(container: container, messages: messages, onOpenPad: { openPad = $0 })
            }
        }
        .sheet(item: $openPad, content: screen)
        .onChange(of: isPadOpen, initial: true) { messages.editingChanged(isEditing: isPadOpen) }
        .modifier(MessageUpkeep(messages: messages))
    }

    @ViewBuilder
    private func screen(for pad: Pad) -> some View {
        switch pad {
        case .movement(let undone):
            AmountPadScreen(model: container.makeAmountPadModel(undone: undone), onSaved: finish)
        case .newLoan(let undone):
            NewLoanScreen(model: container.makeNewLoanModel(undone: undone), onSaved: finish)
        case .newPayment(let person, let direction, let undone):
            NewPaymentScreen(
                model: container.makeNewPaymentModel(for: person, direction, undone: undone),
                onSaved: { finish($0, with: person, direction) }
            )
        }
    }

    private func finish(_ movement: Movement, in category: CoreDomain.Category?) {
        lastSaved = movement
        messages.offerUndo(of: SavedText(movement, in: category).text) { () async throws(DomainError) in
            try await container.movements.undoAdding(movement)
        } onUndone: {
            openPad = .movement(undone: movement)
        }
        openPad = nil
    }

    private func finish(_ loan: Loan) {
        messages.offerUndo(of: SavedLoanText(loan).text) { () async throws(DomainError) in
            try await container.loans.undoAdding(loan)
        } onUndone: {
            openPad = .newLoan(undone: loan)
        }
        openPad = nil
    }

    private func finish(_ payments: [Payment], with person: Person, _ direction: LoanDirection) {
        messages.offerUndo(of: SavedLoanText(payments, with: person, direction).text) {
            () async throws(DomainError) in
            try await container.loans.undoAdding(payments)
        } onUndone: {
            openPad = .newPayment(person, direction, undone: payments)
        }
        openPad = nil
    }

    private var isPadOpen: Bool {
        openPad != nil
    }
}
