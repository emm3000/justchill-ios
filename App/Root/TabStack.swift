import CoreDomain
import CoreUI
import FeatureLoan
import FeatureTransaction
import SwiftUI

/// One tab: its first screen, the pages pushed over it, and the message of what was done in it.
struct TabStack<FirstScreen: View, BottomButton: View>: View {
    let container: AppContainer
    @Binding var place: TabPlace
    @ViewBuilder let firstScreen: FirstScreen
    /// Under the message, always at hand.
    @ViewBuilder let bottomButton: BottomButton

    var body: some View {
        NavigationStack(path: $place.path) {
            firstScreen
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 0) {
                        MessageLine(message: $place.message)
                        bottomButton
                    }
                    .animation(.default, value: place.message)
                }
                .navigationDestination(for: Route.self, destination: screen)
        }
    }

    @ViewBuilder
    private func screen(for route: Route) -> some View {
        switch route {
        case .movement(let movementID):
            EditMovementScreen(
                model: container.makeEditMovementModel(for: movementID),
                onSaved: { place.leave(saying: "Cambios guardados") },
                onDeleted: { place.leave(saying: DeletedText($0, in: $1).text) }
            )
            // A tap on the tab that is already open empties its path, and typed changes would go without asking.
            // Every page that edits hides the tabs for this reason.
            .toolbarVisibility(.hidden, for: .tabBar)
            .onDisappear { MessageLine.announce(place.message) }
        case .person(let person, let direction):
            PersonDebtsScreen(model: container.makePersonDebtsModel(for: person, direction))
        }
    }
}
