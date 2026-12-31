import SwiftUI

/// The places of the app, one tab each. Every tab keeps where it was while another is on screen.
struct RootView: View {
    private enum Place {
        case home, debts
    }

    let container: AppContainer

    @State private var place = Place.home

    var body: some View {
        TabView(selection: $place) {
            Tab("Inicio", systemImage: "house", value: Place.home) {
                HomeTab(container: container, isSelected: place == .home)
            }
            Tab("Deudas", systemImage: "person.2", value: Place.debts) {
                DebtsTab(container: container)
            }
        }
    }
}
