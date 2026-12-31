import CoreUI
import FeatureLoan
import SwiftUI

/// Deudas.
struct DebtsTab: View {
    let container: AppContainer
    let messages: MessageModel
    let onOpenPad: (Pad) -> Void

    @State private var place = TabPlace()

    var body: some View {
        TabStack(container: container, messages: messages, onOpenPad: onOpenPad, place: $place) {
            DebtsScreen(
                model: container.makeDebtsModel(),
                onOpenPerson: { place.open(.person($0, $1)) },
                onAddLoan: { onOpenPad(.newLoan(undone: nil)) }
            )
        } bottomButton: {
            EmptyView()
        }
    }
}
