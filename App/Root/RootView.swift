import CoreDomain
import CoreUI
import FeatureLoan
import FeatureSettings
import FeatureTransaction
import FeatureWelcome
import SwiftUI

/// The welcome while it has to be seen, and then the places of the app, one tab each, with the pad and the messages
/// that go over any of them. Every tab keeps where it was while another is on screen.
struct RootView: View {
    let container: AppContainer

    @State private var welcome: WelcomeModel
    @State private var places: OpenPlaces
    @State private var messages: MessageModel
    @State private var lastSaved: Movement?

    /// The pad opens by itself, over the tabs, when the app closed with it open.
    init(container: AppContainer) {
        self.container = container
        _welcome = State(initialValue: container.makeWelcomeModel())
        _messages = State(initialValue: container.makeMessageModel())
        _places = State(initialValue: OpenPlaces(pad: container.unsavedStore.isEmpty ? nil : .movement(undone: nil)))
    }

    var body: some View {
        // Not a `Group`, which would start its modifiers again with each phase.
        ZStack {
            switch welcome.phase {
            case .deciding:
                // As the launch screen.
                Color(.systemBackground).ignoresSafeArea()
            case .showing:
                WelcomeStack(
                    container: container, messages: messages, onStartNoting: startNoting, onRestored: finishRestore)
            case .over:
                tabs
            }
        }
        .task { await welcome.decide() }
        .modifier(MessageUpkeep(messages: messages))
    }

    private var tabs: some View {
        TabView(selection: $places.tab) {
            Tab("Inicio", systemImage: "house", value: OpenPlaces.Tab.home) {
                HomeTab(
                    container: container,
                    messages: messages,
                    place: $places.home,
                    isCovered: isPadOpen || places.tab != .home,
                    lastSaved: lastSaved,
                    onOpenPad: { places.pad = $0 },
                    onRestored: finishRestore,
                    onLeaveForHome: leaveForHome
                )
            }
            Tab("Resumen", systemImage: "chart.bar", value: OpenPlaces.Tab.report) {
                ReportTab(
                    container: container,
                    messages: messages,
                    place: $places.report,
                    onOpenPad: { places.pad = $0 },
                    onRestored: finishRestore,
                    onLeaveForHome: leaveForHome
                )
            }
            Tab("Deudas", systemImage: "person.2", value: OpenPlaces.Tab.debts) {
                DebtsTab(
                    container: container,
                    messages: messages,
                    place: $places.debts,
                    onOpenPad: { places.pad = $0 },
                    onRestored: finishRestore,
                    onLeaveForHome: leaveForHome
                )
            }
        }
        .sheet(item: $places.pad, content: screen)
        .onChange(of: isPadOpen, initial: true) { messages.editingChanged(isEditing: isPadOpen) }
    }

    @ViewBuilder
    private func screen(for pad: Pad) -> some View {
        switch pad {
        case .movement(let undone):
            AmountPadScreen(
                model: container.makeAmountPadModel(undone: undone),
                newCategoryPage: { new, onCreated in
                    CategoryFormScreen(model: container.makeCategoryFormModel(for: new), onCreated: onCreated)
                },
                newAccountForm: { onAdded in
                    AccountFormSheet(model: container.makeAccountFormModel(), onAdded: onAdded)
                },
                onSaved: finish
            )
        case .newLoan(let undone):
            NewLoanScreen(model: container.makeNewLoanModel(undone: undone), onSaved: finish)
        case .newPayment(let person, let direction, let undone):
            NewPaymentScreen(
                model: container.makeNewPaymentModel(for: person, direction, undone: undone),
                onSaved: { finish($0, with: person, direction) }
            )
        }
    }

    private func startNoting() {
        guard welcome.startNoting() else { return }
        places.pad = .movement(undone: nil)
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

    private func leaveForHome(saying text: String) {
        places.closeTabOnScreenAndShowHome()
        // The tab that would tell it may be off screen by now, and the message would wait for ever.
        messages.editingChanged(isEditing: false)
        messages.say(text)
    }

    /// Everything open is about a ledger that is no longer there, and so is what was typed on a pad that the system
    /// closed and nobody has seen again.
    private func finishRestore(_ restored: RestoredCopy) {
        welcome.restoreLanded()
        container.unsavedStore.forget()
        places = OpenPlaces()
        messages.say(restored.text)
    }

    private var isPadOpen: Bool {
        places.pad != nil
    }
}
