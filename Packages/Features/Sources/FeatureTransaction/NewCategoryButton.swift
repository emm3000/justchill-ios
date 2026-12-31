import CoreUI
import SwiftUI

/// Opens the page of a new Category: "Nueva", or "Crear «Mascotas»" when the word that was searched can be one.
struct NewCategoryButton: View {
    /// Nil for "Nueva".
    let name: String?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Label {
                Text(verbatim: title)
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: "plus")
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityLabel(Text(verbatim: spokenText))
    }

    var title: String {
        name.map { "Crear «\($0)»" } ?? "Nueva"
    }

    var spokenText: String {
        name == nil ? "Nueva categoría" : title
    }
}

#if DEBUG
#Preview {
    List {
        NewCategoryButton(name: nil, onTap: {})
        NewCategoryButton(name: "Mascotas", onTap: {})
    }
}
#endif
