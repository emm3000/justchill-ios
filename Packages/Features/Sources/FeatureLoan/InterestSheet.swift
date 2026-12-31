import CoreDomain
import CoreUI
import SwiftUI

/// The Interest of what a pad or a page has open. However it is closed, the percentage stays.
struct InterestSheet: View {
    private static let label = "Porcentaje sobre el monto"
    private static let refusal = "El interés llega hasta 100%"

    let model: any InterestEditing

    /// What the field holds. It can run ahead of the model, which refuses what does not fit.
    @State private var draft: String
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(model: any InterestEditing) {
        self.model = model
        _draft = State(initialValue: model.typedInterest.text)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField(text: $draft, prompt: Text(verbatim: "ej. 10")) {
                            Text(verbatim: Self.label)
                        }
                        .focused($isFocused)
                        .keyboardType(.decimalPad)
                        Text(verbatim: "%")
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                } header: {
                    Text(verbatim: Self.label)
                        .textCase(nil)
                        // The field says it already.
                        .accessibilityHidden(true)
                } footer: {
                    if model.typedInterest.isAboveHighest {
                        Text(verbatim: Self.refusal)
                            .foregroundStyle(.red)
                    }
                }
            }
            .neutralTint()
            .navigationTitle(Text(verbatim: "Interés"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
        .onAppear { isFocused = true }
        .onChange(of: draft, write)
        .onDisappear(perform: model.closeInterest)
    }

    private func write() {
        model.changeInterest(to: draft)
        guard draft != model.typedInterest.text else { return }
        draft = model.typedInterest.text
        guard model.typedInterest.isAboveHighest else { return }
        AccessibilityNotification.Announcement(Self.refusal).post()
    }
}

#if DEBUG
private struct InterestPreview: View {
    var typed: [String] = []

    var body: some View {
        InterestSheet(model: makeModel())
    }

    private func makeModel() -> NewLoanModel {
        let model = NewLoanModel(loans: PreviewLoans.repository(), clock: PreviewLoans.clock, timeZone: .gmt)
        for text in typed { model.changeInterest(to: text) }
        return model
    }
}

#Preview("Empty") {
    InterestPreview()
}

#Preview("With a percentage") {
    InterestPreview(typed: ["7.5"])
}

#Preview("Above 100, largest text") {
    InterestPreview(typed: ["10", "101"])
        .dynamicTypeSize(.accessibility5)
}
#endif
