import CoreDomain
import SwiftUI

public struct AmountSheet: View {
    private let question: String
    private let lineUnderQuestion: String?
    private let onChange: (Amount) -> Void

    /// The page can get another Amount from elsewhere while this is open.
    @State private var openedAmount: Amount
    @State private var typedAmount: TypedAmount
    @Environment(\.dismiss) private var dismiss

    public init(
        question: String = "¿Cuánto fue?", lineUnderQuestion: String? = nil, amount: Amount,
        onChange: @escaping (Amount) -> Void
    ) {
        self.question = question
        self.lineUnderQuestion = lineUnderQuestion
        self.onChange = onChange
        _openedAmount = State(initialValue: amount)
        _typedAmount = State(initialValue: TypedAmount(amount))
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(verbatim: question)
                        .font(.headline)
                        .minimumScaleFactor(0.4)
                    if let lineUnderQuestion {
                        Text(verbatim: lineUnderQuestion)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.center)
                TypedAmountLine(typedAmount: typedAmount)
                Spacer()
                AmountKeypad(onKey: { key in edit { $0.press(key) } }, onClear: { edit { $0.clear() } })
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
#Preview("Usual text") {
    AmountSheet(amount: (try? Amount(cents: 1_850)) ?? .zero, onChange: { _ in })
}

#Preview("Share of a Split, largest text") {
    AmountSheet(
        question: "¿Cuánto le toca a María Fernanda de los Ángeles?",
        lineUnderQuestion: "El gasto fue de S/\u{00A0}45.00.",
        amount: (try? Amount(cents: 1_250)) ?? .zero, onChange: { _ in }
    )
    .dynamicTypeSize(.accessibility5)
}

#Preview("Largest Amount, largest text") {
    AmountSheet(amount: (try? Amount(cents: 999_999_999)) ?? .zero, onChange: { _ in })
        .dynamicTypeSize(.accessibility5)
}
#endif
