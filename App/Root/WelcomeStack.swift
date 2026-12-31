import CoreUI
import FeatureSettings
import FeatureWelcome
import SwiftUI

/// The welcome, before there are tabs, and "Traer una copia" over it.
struct WelcomeStack: View {
    let container: AppContainer
    let messages: MessageModel
    let onStartNoting: () -> Void
    let onRestored: (RestoredCopy) -> Void

    @State private var isRestoreOpen = false

    var body: some View {
        NavigationStack {
            WelcomeScreen(onStartNoting: onStartNoting, onOpenRestore: { isRestoreOpen = true })
                .safeAreaInset(edge: .bottom) { messageLines }
                .navigationDestination(isPresented: $isRestoreOpen) {
                    RestoreScreen(
                        model: container.restore,
                        onRestored: onRestored,
                        onCopySaved: { messages.say("Listo, tu copia quedó guardada.") }
                    )
                    .safeAreaInset(edge: .bottom) { messageLines }
                }
        }
    }

    private var messageLines: some View {
        MessageLines(
            offer: messages.offer,
            notice: messages.notice,
            onUndo: { Task { await messages.undo() } },
            onDismiss: messages.dismissOffer
        )
    }
}
