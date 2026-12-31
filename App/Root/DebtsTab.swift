import CoreUI
import FeatureLoan
import FeatureSettings
import SwiftUI

/// Deudas.
struct DebtsTab: View {
    let container: AppContainer
    let messages: MessageModel
    @Binding var place: TabPlace
    let onOpenPad: (Pad) -> Void
    let onRestored: (RestoredCopy) -> Void

    var body: some View {
        TabStack(
            container: container, messages: messages, onOpenPad: onOpenPad, place: $place, onRestored: onRestored
        ) {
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
