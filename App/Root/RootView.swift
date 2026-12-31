import CoreDomain
import CoreUI
import FeatureLoan
import FeatureSettings
import FeatureTransaction
import SwiftUI

/// The places of the app, one tab each, with the pad and the messages that go over any of them.
/// Every tab keeps where it was while another is on screen.
struct RootView: View {
    let container: AppContainer

    @State private var places: OpenPlaces
    @State private var messages: MessageModel
    @State private var lastSaved: Movement?

    /// The pad opens by itself when the app closed with it open.
    init(container: AppContainer) {
        self.container = container
        _messages = State(initialValue: container.makeMessageModel())
        _places = State(initialValue: OpenPlaces(pad: container.unsavedStore.isEmpty ? nil : .movement(undone: nil)))
    }

    var body: some View {
        TabView(selection: $places.tab) {
            Tab("Inicio", systemImage: "house", value: OpenPlaces.Tab.home) {
                HomeTab(
                    container: container,
                    messages: messages,
                    place: $places.home,
                    isCovered: isPadOpen || places.tab != .home,
                    lastSaved: lastSaved,
                    onOpenPad: { places.pad = $0 },
                    onRestored: finishRestore
                )
            }
            Tab("Resumen", systemImage: "chart.bar", value: OpenPlaces.Tab.report) {
                ReportTab(
                    container: container,
                    messages: messages,
                    place: $places.report,
                    onOpenPad: { places.pad = $0 },
                    onRestored: finishRestore
                )
            }
            Tab("Deudas", systemImage: "person.2", value: OpenPlaces.Tab.debts) {
                DebtsTab(
                    container: container,
                    messages: messages,
                    place: $places.debts,
                    onOpenPad: { places.pad = $0 },
                    onRestored: finishRestore
                )
            }
        }
        .sheet(item: $places.pad, content: screen)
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
            places.pad = .movement(undone: movement)
        }
        places.pad = nil
    }

    private func finish(_ loan: Loan) {
        messages.offerUndo(of: SavedLoanText(loan).text) { () async throws(DomainError) in
            try await container.loans.undoAdding(loan)
        } onUndone: {
            places.pad = .newLoan(undone: loan)
        }
        places.pad = nil
    }

    private func finish(_ payments: [Payment], with person: Person, _ direction: LoanDirection) {
        messages.offerUndo(of: SavedLoanText(payments, with: person, direction).text) {
            () async throws(DomainError) in
            try await container.loans.undoAdding(payments)
        } onUndone: {
            places.pad = .newPayment(person, direction, undone: payments)
        }
        places.pad = nil
    }

    /// Everything open is about a ledger that is no longer there. A pad that closes forgets what was typed.
    private func finishRestore(_ restored: RestoredCopy) {
        places = OpenPlaces()
        messages.say(restored.text)
    }

    private var isPadOpen: Bool {
        places.pad != nil
    }
}
