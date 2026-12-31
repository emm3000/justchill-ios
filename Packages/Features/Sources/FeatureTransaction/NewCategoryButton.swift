import CoreUI
import SwiftUI

struct NewCategoryButton: View {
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
