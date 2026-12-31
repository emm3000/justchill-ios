import CoreDomain
import SwiftUI

/// The Amount of what a page edits, its big figure. A tap opens its choice.
public struct AmountButton: View {
    private let money: MoneyText
    private let onTap: () -> Void

    public init(money: MoneyText, onTap: @escaping () -> Void) {
        self.money = money
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            Text(verbatim: money.text)
                .font(.largeTitle.bold())
                .monospacedDigit()
                .foregroundStyle(money.sign.tint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
        }
        .accessibilityLabel(Text(verbatim: money.spokenText))
        .accessibilityHint(Text(verbatim: "Cambiar el monto"))
    }
}

#if DEBUG
#Preview("Usual text") {
    AmountButton(money: MoneyText((try? Amount(cents: 18_000)) ?? .zero)) {}
}

#Preview("Largest Amount, largest text") {
    AmountButton(money: MoneyText((try? Amount(cents: 999_999_999)) ?? .zero)) {}
        .dynamicTypeSize(.accessibility5)
}
#endif
