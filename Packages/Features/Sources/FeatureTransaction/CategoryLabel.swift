import CoreDomain
import CoreUI
import SwiftUI

/// A Category in a list: its icon in its colour, and its name.
struct CategoryLabel: View {
    let category: CoreDomain.Category

    var body: some View {
        Label {
            Text(verbatim: category.name)
                .foregroundStyle(.primary)
        } icon: {
            if let look = CategoryLook(iconID: category.iconID, colorID: category.colorID) {
                Image(systemName: look.symbolName)
                    .foregroundStyle(look.color)
            }
        }
    }
}

#if DEBUG
#Preview {
    List {
        CategoryLabel(
            category: CoreDomain.Category(
                id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend,
                createdAt: Date(timeIntervalSince1970: 0)))
    }
}
#endif
