import CoreDomain
import CoreUI
import FeatureTransaction
import SwiftUI

/// The places of the app, one tab each, with the pad and the messages that go over any of them.
/// Every tab keeps where it was while another is on screen.
struct RootView: View {
    private enum Place {
        case home, debts
    }

    let container: AppContainer

    @State private var place = Place.home
    @State private var messages: MessageModel
    @State private var isPadOpen: Bool
    @State private var lastSaved: Movement?

    /// The pad opens by itself when the app closed with it open.
    init(container: AppContainer) {
        self.container = container
        _messages = State(initialValue: container.makeMessageModel())
        _isPadOpen = State(initialValue: !container.unsavedStore.isEmpty)
    }

    var body: some View {
        TabView(selection: $place) {
            Tab("Inicio", systemImage: "house", value: Place.home) {
                HomeTab(
                    container: container,
                    messages: messages,
                    isCovered: isPadOpen || place != .home,
                    lastSaved: lastSaved,
                    onOpenPad: { isPadOpen = true }
                )
            }
            Tab("Deudas", systemImage: "person.2", value: Place.debts) {
                DebtsTab(container: container, messages: messages)
            }
        }
        .sheet(isPresented: $isPadOpen) {
            AmountPadScreen(model: container.makeAmountPadModel(), onSaved: finishPad)
        }
        .onChange(of: isPadOpen, initial: true) { messages.editingChanged(isEditing: isPadOpen) }
        .modifier(MessageUpkeep(messages: messages))
    }

    private func finishPad(_ movement: Movement, in category: CoreDomain.Category?) {
        lastSaved = movement
        messages.offerUndo(of: SavedText(movement, in: category).text) { () async throws(DomainError) in
            try await container.movements.undoAdding(movement)
        } onUndone: {
            container.unsavedStore.bringBack(movement)
            isPadOpen = true
        }
        isPadOpen = false
    }
}
