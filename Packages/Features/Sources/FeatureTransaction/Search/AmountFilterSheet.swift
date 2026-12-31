import CoreDomain
import CoreUI
import SwiftUI

/// "Monto": the Amounts that Buscar lets pass. It applies when it closes, in whatever way.
struct AmountFilterSheet: View {
    let onClose: (_ lower: TypedRangeEnd, _ upper: TypedRangeEnd) -> Void

    @State private var lower: TypedRangeEnd
    @State private var upper: TypedRangeEnd
    @FocusState private var isTypingLower: Bool
    @Environment(\.dismiss) private var dismiss

    init(amounts: AmountRange?, onClose: @escaping (_ lower: TypedRangeEnd, _ upper: TypedRangeEnd) -> Void) {
        self.onClose = onClose
        _lower = State(initialValue: TypedRangeEnd(amounts?.lower))
        _upper = State(initialValue: TypedRangeEnd(amounts?.upper))
    }

    var body: some View {
        NavigationStack {
            Form {
                RangeEndField(name: "Desde", prompt: "Sin mínimo", end: $lower)
                    .focused($isTypingLower)
                RangeEndField(name: "Hasta", prompt: "Sin máximo", end: $upper)
            }
            .neutralTint()
            // The key of a keyboard that has one.
            .onSubmit { dismiss() }
            .navigationTitle(Text(verbatim: "Monto"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if lower != .empty || upper != .empty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Quitar") {
                            lower = .empty
                            upper = .empty
                            dismiss()
                        }
                        .accessibilityLabel(Text(verbatim: "Quitar el filtro"))
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
        .onAppear { isTypingLower = true }
        // Reached by "Listo", by "Quitar" and by a swipe down alike.
        .onDisappear { onClose(lower, upper) }
    }
}

private struct RangeEndField: View {
    let name: String
    let prompt: String
    @Binding var end: TypedRangeEnd

    /// What the field holds. It can run ahead of `end`, which refuses what does not fit.
    @State private var draft: String

    init(name: String, prompt: String, end: Binding<TypedRangeEnd>) {
        self.name = name
        self.prompt = prompt
        _end = end
        _draft = State(initialValue: end.wrappedValue.text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: name)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            HStack(spacing: 4) {
                if !draft.isEmpty {
                    Text(verbatim: "S/")
                        .accessibilityHidden(true)
                }
                TextField(text: $draft, prompt: Text(verbatim: prompt)) {
                    Text(verbatim: name)
                }
                .keyboardType(.decimalPad)
                .monospacedDigit()
            }
        }
        .onChange(of: draft) {
            end = TypedRangeEnd(draft) ?? end
            // Puts back what there was when it is refused, and drops the symbol of a pasted Amount.
            if draft != end.text { draft = end.text }
        }
    }
}

#if DEBUG
#Preview("Empty") {
    AmountFilterSheet(amounts: nil, onClose: { _, _ in })
}

#Preview("With a range") {
    AmountFilterSheet(
        amounts: AmountRange(from: TypedRangeEnd("10")?.amount, to: TypedRangeEnd("50")?.amount), onClose: { _, _ in })
}

#Preview("Largest text") {
    AmountFilterSheet(amounts: AmountRange(from: TypedRangeEnd("9999999.99")?.amount, to: nil), onClose: { _, _ in })
        .dynamicTypeSize(.accessibility5)
}
#endif
