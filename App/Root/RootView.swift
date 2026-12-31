import CoreDomain
import CoreUI
import FeatureTransaction
import SwiftUI

/// The places of the app, one tab each, with the pad and the messages that go over any of them.
/// Every tab keeps where it was while another is on screen.
struct RootView: View {
    private enum Place {
        case home, report, debts
    }

    private enum Pad: Identifiable {
        /// Empty, or as it was when the system closed the app.
        case usual
        /// The one that "Deshacer" brings back, with what had been saved.
        case undone(Movement)

        var id: MovementID? {
            undoneMovement?.id
        }

        var undoneMovement: Movement? {
            switch self {
            case .usual: nil
            case .undone(let movement): movement
            }
        }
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
        _openPad = State(initialValue: container.unsavedStore.isEmpty ? nil : .usual)
    }

    var body: some View {
        TabView(selection: $place) {
            Tab("Inicio", systemImage: "house", value: Place.home) {
                HomeTab(
                    container: container,
                    messages: messages,
                    isCovered: isPadOpen || place != .home,
                    lastSaved: lastSaved,
                    onOpenPad: { openPad = .usual }
                )
            }
            Tab("Resumen", systemImage: "chart.bar", value: Place.report) {
                ReportTab(container: container, messages: messages)
            }
            Tab("Deudas", systemImage: "person.2", value: Place.debts) {
                DebtsTab(container: container, messages: messages)
            }
        }
        .sheet(item: $openPad) { pad in
            AmountPadScreen(model: container.makeAmountPadModel(undone: pad.undoneMovement), onSaved: finishPad)
        }
        .onChange(of: isPadOpen, initial: true) { messages.editingChanged(isEditing: isPadOpen) }
        .modifier(MessageUpkeep(messages: messages))
    }

    private func finishPad(_ movement: Movement, in category: CoreDomain.Category?) {
        lastSaved = movement
        messages.offerUndo(of: SavedText(movement, in: category).text) { () async throws(DomainError) in
            try await container.movements.undoAdding(movement)
        } onUndone: {
            openPad = .undone(movement)
        }
        openPad = nil
    }

    private var isPadOpen: Bool {
        openPad != nil
    }
}
