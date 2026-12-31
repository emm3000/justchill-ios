import CoreDomain
import CoreUI
import FeatureTransaction
import SwiftUI

/// Inicio, with "Anotar" at hand.
struct HomeTab: View {
    let container: AppContainer
    /// False while another tab is on screen.
    let isSelected: Bool

    @State private var place = TabPlace()
    @State private var isPadOpen: Bool
    @State private var lastSaved: Movement?

    /// The pad opens by itself when the app closed with it open.
    init(container: AppContainer, isSelected: Bool) {
        self.container = container
        self.isSelected = isSelected
        _isPadOpen = State(initialValue: !container.unsavedStore.isEmpty)
    }

    var body: some View {
        TabStack(container: container, place: $place) {
            HomeScreen(
                model: container.makeHomeModel(),
                isCovered: isPadOpen || !place.path.isEmpty || !isSelected,
                lastSaved: lastSaved,
                onOpenMovement: { place.open(.movement($0)) }
            )
        } bottomButton: {
            AccentButton("Anotar", action: openPad)
                .accessibilityLabel(Text(verbatim: "Anotar movimiento"))
                .padding()
        }
        .sheet(isPresented: $isPadOpen) {
            MessageLine.announce(place.message)
        } content: {
            AmountPadScreen(model: container.makeAmountPadModel()) { movement, category in
                lastSaved = movement
                place.message = SavedText(movement, in: category).text
                isPadOpen = false
            }
        }
    }

    private func openPad() {
        place.message = nil
        isPadOpen = true
    }
}
