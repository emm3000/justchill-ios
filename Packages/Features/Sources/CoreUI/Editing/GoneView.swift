import SwiftUI

/// In place of what a page edits, when it is no longer in the ledger.
public struct GoneView: View {
    private let title: String
    private let description: String
    private let onLeave: () -> Void

    public init(_ title: String, description: String, onLeave: @escaping () -> Void) {
        self.title = title
        self.description = description
        self.onLeave = onLeave
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "trash")
        } description: {
            Text(verbatim: description)
        } actions: {
            Button("Volver", action: onLeave)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .neutralTint()
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    GoneView("Este movimiento ya no está", description: "Lo borraste, o trajiste una copia que no lo tenía.") {}
}

#Preview("Largest text") {
    GoneView("Este movimiento ya no está", description: "Lo borraste, o trajiste una copia que no lo tenía.") {}
        .dynamicTypeSize(.accessibility5)
}
#endif
