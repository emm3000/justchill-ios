import CoreDomain
import CoreUI
import FeatureSettings
import FeatureTransaction
import SwiftUI

/// Inicio, with "Anotar" at hand.
struct HomeTab: View {
    private static let spaceAbove: CGFloat = 16
    private static let spaceUnderMessage: CGFloat = 12

    let container: AppContainer
    let messages: MessageModel
    @Binding var place: TabPlace
    /// While another tab or the pad is over it.
    let isCovered: Bool
    let lastSaved: Movement?
    let onOpenPad: (Pad) -> Void
    let onRestored: (RestoredCopy) -> Void
    let onLeaveForHome: (String) -> Void

    var body: some View {
        TabStack(
            container: container, messages: messages, onOpenPad: onOpenPad, place: $place, onRestored: onRestored,
            onLeaveForHome: onLeaveForHome
        ) {
            HomeScreen(
                model: container.makeHomeModel(),
                isCovered: isCovered || !place.path.isEmpty,
                lastSaved: lastSaved,
                onOpenLimit: { place.open(.limit) },
                onOpenMovement: { place.open(.movement($0)) },
                onOpenSearch: { place.open(.search) },
                onOpenSettings: { place.open(.settings) },
                onOpenRestore: { place.open(.restore) }
            )
        } bottomButton: {
            AccentButton("Anotar") { onOpenPad(.movement(undone: nil)) }
                .accessibilityLabel(Text(verbatim: "Anotar movimiento"))
                .padding([.horizontal, .bottom])
                .padding(.top, hasMessage ? Self.spaceUnderMessage : Self.spaceAbove)
        }
    }

    private var hasMessage: Bool {
        messages.offer != nil || messages.notice != nil
    }
}
