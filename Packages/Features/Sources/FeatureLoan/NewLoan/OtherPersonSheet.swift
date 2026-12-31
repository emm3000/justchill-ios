import CoreDomain
import CoreUI
import SwiftUI

/// "Otra persona": a name typed by hand, or a known one found by it. However it is closed, the name stays.
struct OtherPersonSheet: View {
    let model: NewLoanModel
    let onTap: (Person) -> Void
    let onSaveTyped: () -> Void

    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        text: Binding(get: { model.typedName }, set: model.changeName),
                        prompt: Text(verbatim: "ej. Ana")
                    ) {
                        Text(verbatim: "Nombre")
                    }
                    .focused($isFocused)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                } header: {
                    QuestionHeader(question: model.direction.whoQuestionInFull)
                } footer: {
                    if let refusal = model.refusal {
                        Text(verbatim: refusal.text)
                            .foregroundStyle(.red)
                    }
                }
                if !model.foundPeople.isEmpty {
                    Section {
                        ForEach(model.foundPeople, id: \.key, content: row)
                    }
                }
            }
            .neutralTint()
            .safeAreaInset(edge: .bottom) {
                AccentButton("Guardar \(MoneyText(model.typedAmount.amount).text)", action: onSaveTyped)
                    .disabled(model.isNameBlank)
                    .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
        .disabled(!model.acceptsTaps)
        .interactiveDismissDisabled(!model.acceptsTaps)
        .onAppear { isFocused = true }
    }

    private func row(_ person: Person) -> some View {
        Button {
            onTap(person)
        } label: {
            Text(verbatim: person.name)
                .foregroundStyle(.primary)
        }
        .accessibilityLabel(
            Text(verbatim: person.spokenName(saving: model.typedAmount.amount, model.direction)))
    }
}

#if DEBUG
import CoreTesting

private struct OtherPersonPreview: View {
    var name = ""
    var direction = LoanDirection.lent
    var loans = PreviewLoans.repository(PreviewLoans.everybody + PreviewLoans.longName)
    var taps = false

    @State private var model: NewLoanModel?

    var body: some View {
        Group {
            if let model { OtherPersonSheet(model: model, onTap: { _ in }, onSaveTyped: {}) }
        }
        .task {
            let model = NewLoanModel(loans: loans, clock: PreviewLoans.clock, timeZone: .gmt)
            model.change(to: direction)
            model.press(.digit(.five))
            model.changeName(to: name)
            self.model = model
            if taps { _ = await model.saveWithTypedName() }
            await model.observe()
        }
    }
}

#Preview("Nothing typed") {
    OtherPersonPreview()
}

#Preview("Borrowed, with a name") {
    OtherPersonPreview(name: "an", direction: .borrowed)
}

#Preview("\"Tú\" refused") {
    OtherPersonPreview(name: "Tú", taps: true)
}

#Preview("The save failed, largest text") {
    OtherPersonPreview(name: "Marta", loans: PreviewLoans.repository(writeFailure: .storageFailure), taps: true)
        .dynamicTypeSize(.accessibility5)
}
#endif
