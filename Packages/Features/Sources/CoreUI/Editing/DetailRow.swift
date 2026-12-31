import SwiftUI

public struct DetailRow: View {
    private let label: String
    private let value: String
    private let symbolName: String?
    private let symbolColor: Color
    private let onTap: () -> Void

    public init(
        label: String,
        value: String,
        symbolName: String? = nil,
        symbolColor: Color = .secondary,
        onTap: @escaping () -> Void
    ) {
        self.label = label
        self.value = value
        self.symbolName = symbolName
        self.symbolColor = symbolColor
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            LabeledContent {
                HStack(spacing: 8) {
                    if let symbolName {
                        Image(systemName: symbolName)
                            .foregroundStyle(symbolColor)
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
            DetailRow(label: "En qué", value: "Comida", symbolName: "fork.knife", symbolColor: .orange) {}
            DetailRow(label: "Con qué", value: "BCP", symbolName: AccountLook.symbolName(of: .bank)) {}
            DetailRow(label: "De dónde vino", value: "Sin categoría", symbolName: CategoryLook.noCategory.symbolName) {}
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
