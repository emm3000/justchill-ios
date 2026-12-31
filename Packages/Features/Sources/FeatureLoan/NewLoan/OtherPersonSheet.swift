import CoreDomain
import CoreUI
import SwiftUI

/// "Otra persona" on the pad of a new debt, where it saves. However it is closed, the name stays.
struct OtherPersonSheet: View {
    let model: NewLoanModel
    let onTap: (Person) -> Void
    let onSaveTyped: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            OtherPersonForm(
                question: model.direction.whoQuestionInFull,
                name: Binding(get: { model.typedName }, set: model.changeName),
                refusal: model.refusal?.text,
                people: model.foundPeople,
                doneTitle: "Guardar \(MoneyText(model.typedAmount.amount).text)",
                isNameBlank: model.isNameBlank,
                spokenName: { $0.spokenName(saving: model.typedAmount.amount, model.direction) },
                onTap: onTap,
                onDone: onSaveTyped
            )
            .toolbar { CloseButton { dismiss() } }
        }
        .disabled(!model.acceptsTaps)
        .interactiveDismissDisabled(!model.acceptsTaps)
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
