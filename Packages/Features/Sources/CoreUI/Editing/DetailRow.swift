import SwiftUI

/// One value of what a page edits, with its label. A tap opens its choice.
public struct DetailRow: View {
    private let label: String
    private let value: String
    private let look: CategoryLook?
    private let onTap: () -> Void

    /// Only a Category has a `look`.
    public init(label: String, value: String, look: CategoryLook? = nil, onTap: @escaping () -> Void) {
        self.label = label
        self.value = value
        self.look = look
        self.onTap = onTap
    }

    public var body: some View {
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
