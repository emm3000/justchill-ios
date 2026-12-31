import CoreUI
import SwiftUI

/// One value of the Movement with its label. A tap opens its choice.
struct DetailRow: View {
    let label: String
    let value: String
    /// Only a Category has one.
    var look: CategoryLook?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            LabeledContent {
                HStack(spacing: 8) {
                    if let look {
                        Image(systemName: look.symbolName)
                            .foregroundStyle(look.color)
                    }
                    Text(verbatim: value)
                        .foregroundStyle(.secondary)
                }
            } label: {
                Text(verbatim: label)
                    .foregroundStyle(.primary)
            }
        }
        .accessibilityLabel(Text(verbatim: "\(label): \(value)"))
        .accessibilityHint(Text(verbatim: "Cambiar"))
    }
}

#if DEBUG
private struct DetailRowSamples: View {
    var body: some View {
        List {
            DetailRow(label: "En qué", value: "Comida", look: CategoryLook(iconID: "food", colorID: "orange")) {}
            DetailRow(label: "De dónde vino", value: "Sin categoría", look: .noCategory) {}
            DetailRow(label: "Cuándo", value: "Miércoles 31 de diciembre de 2025") {}
            DetailRow(label: "Nota", value: "Regalo para la abuela y su torta de cumpleaños") {}
        }
        .neutralTint()
    }
}

#Preview("Usual text") {
    DetailRowSamples()
}

#Preview("Largest text") {
    DetailRowSamples()
        .dynamicTypeSize(.accessibility5)
}
#endif
