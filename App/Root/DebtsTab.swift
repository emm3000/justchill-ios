import FeatureLoan
import SwiftUI

/// Deudas.
struct DebtsTab: View {
    let container: AppContainer

    @State private var place = TabPlace()

    var body: some View {
        TabStack(container: container, place: $place) {
            DebtsScreen(
                model: container.makeDebtsModel(),
                onOpenPerson: { place.open(.person($0, $1)) }
            )
        } bottomButton: {
            EmptyView()
        }
    }
}
