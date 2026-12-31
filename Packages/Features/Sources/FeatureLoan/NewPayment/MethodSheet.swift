import CoreDomain
import CoreUI
import SwiftUI

/// "¿Cómo se pagó?". Picking one closes it.
struct MethodSheet: View {
    let pickedMethod: PaymentMethod
    let onPick: (PaymentMethod) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(PaymentMethod.allCases, id: \.self) { method in
                        ChoiceRow(method.name, isPicked: method == pickedMethod) {
                            onPick(method)
                            dismiss()
                        }
                    }
                } header: {
                    QuestionHeader(question: "¿Cómo se pagó?")
                }
            }
            .neutralTint()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    MethodSheet(pickedMethod: .cash, onPick: { _ in })
}

#Preview("Largest text") {
    MethodSheet(pickedMethod: .transfer, onPick: { _ in })
        .dynamicTypeSize(.accessibility5)
}
#endif
