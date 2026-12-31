import CoreDomain
import CoreUI
import FeatureTransaction
import SwiftUI

struct RootView: View {
    private static let timeToReadMessage = Duration.seconds(4)

    let container: AppContainer

    @State private var path: [Route] = []
    @State private var isPadOpen: Bool
    @State private var lastSaved: Movement?
    /// What the last save or delete says, while it is on screen.
    @State private var message: String?

    /// The pad opens by itself when the app closed with it open.
    init(container: AppContainer) {
        self.container = container
        _isPadOpen = State(initialValue: !container.unsavedStore.isEmpty)
    }

    var body: some View {
        NavigationStack(path: $path) {
            HomeScreen(
                model: container.makeHomeModel(),
                isCovered: isPadOpen || !path.isEmpty,
                lastSaved: lastSaved,
                onOpenMovement: { open(.movement($0)) }
            )
            .safeAreaInset(edge: .bottom) { messageAndButton }
            .navigationDestination(for: Route.self, destination: screen)
        }
        .sheet(isPresented: $isPadOpen, onDismiss: announceMessage) {
            AmountPadScreen(model: container.makeAmountPadModel()) { movement, category in
                lastSaved = movement
                message = SavedText(movement, in: category).text
                isPadOpen = false
            }
        }
    }

    @ViewBuilder
    private func screen(for route: Route) -> some View {
        switch route {
        case .movement(let movementID):
            EditMovementScreen(
                model: container.makeEditMovementModel(for: movementID),
                onSaved: { leave(saying: "Cambios guardados") },
                onDeleted: { leave(saying: DeletedText($0, in: $1).text) }
            )
            .onDisappear(perform: announceMessage)
        }
    }

    private var messageAndButton: some View {
        VStack(spacing: 12) {
            if let message {
                Text(verbatim: message)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.regularMaterial, in: .rect(cornerRadius: 12))
                    .transition(.opacity)
            }
            AccentButton("Anotar", action: openPad)
                .accessibilityLabel(Text(verbatim: "Anotar movimiento"))
        }
        .padding()
        .animation(.default, value: message)
        .task(id: message) { await hideMessageOnceRead() }
    }

    private func open(_ route: Route) {
        message = nil
        path.append(route)
    }

    private func leave(saying text: String) {
        message = text
        _ = path.popLast()
    }

    private func openPad() {
        message = nil
        isPadOpen = true
    }

    /// Said once what was open is gone, because closing it cuts off what VoiceOver is saying.
    private func announceMessage() {
        guard let message else { return }
        AccessibilityNotification.Announcement(message).post()
    }

    private func hideMessageOnceRead() async {
        guard message != nil else { return }
        try? await Task.sleep(for: Self.timeToReadMessage)
        guard !Task.isCancelled else { return }
        message = nil
    }
}
