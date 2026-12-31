import CoreDomain
import CoreUI
import SwiftUI

/// "¿Cuánto fue?": the Amount of a stored Movement, typed again. However it is closed, what was typed stays.
struct AmountSheet: View {
    let onChange: (Amount) -> Void

    /// The page can get another Amount from elsewhere while this is open.
    @State private var openedAmount: Amount
    @State private var typedAmount: TypedAmount
    @Environment(\.dismiss) private var dismiss

    init(amount: Amount, onChange: @escaping (Amount) -> Void) {
        self.onChange = onChange
        _openedAmount = State(initialValue: amount)
        _typedAmount = State(initialValue: TypedAmount(amount))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(verbatim: "¿Cuánto fue?")
                    .font(.headline)
                TypedAmountLine(typedAmount: typedAmount)
                Spacer()
                AmountKeypad(onKey: press) { edit { $0.clear() } }
            }
            .padding([.horizontal, .bottom])
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                CloseButton { dismiss() }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        keepTyped()
                        dismiss()
                    }
                    .disabled(typedAmount.amount == .zero)
                }
            }
        }
        // Reached by "Cerrar" and by a swipe down alike.
        .onDisappear(perform: keepTyped)
    }

    private func press(_ key: AmountKeypadKey) {
        switch key {
        case .digit(let digit): edit { $0.enter(digit) }
        case .decimalPoint: edit { $0.enterDecimalPoint() }
        case .delete: edit { $0.deleteLast() }
        }
    }

    private func edit(_ change: (inout TypedAmount) -> Void) {
        change(&typedAmount)
        AccessibilityNotification.Announcement(typedAmount.spokenText).post()
    }

    /// With nothing typed there is nothing to keep.
    private func keepTyped() {
        guard typedAmount.amount != openedAmount else { return }
        onChange(typedAmount.amount)
    }
}

#if DEBUG
#Preview("Spend") {
    AmountSheet(amount: (try? Amount(cents: 1_850)) ?? .zero, onChange: { _ in })
}

#Preview("Largest Amount, largest text") {
    AmountSheet(amount: (try? Amount(cents: 999_999_999)) ?? .zero, onChange: { _ in })
        .dynamicTypeSize(.accessibility5)
}
#endif
