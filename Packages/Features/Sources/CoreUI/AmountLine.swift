import CoreDomain
import SwiftUI

public struct AmountLine<Label: View>: View {
    private let money: MoneyText?
    private let label: Label

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(money: MoneyText?, @ViewBuilder label: () -> Label) {
        self.money = money
        self.label = label()
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    public var body: some View {
        layout {
            label
                .frame(maxWidth: .infinity, alignment: .leading)
            if let money {
                Text(verbatim: money.text)
                    .monospacedDigit()
                    .foregroundStyle(money.sign.tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    // A long label wraps before the Amount shrinks.
                    .layoutPriority(1)
                    .accessibilityLabel(Text(verbatim: money.spokenText))
            }
        }
        // A row can offer less height than the text needs, and the Amount would shrink to fit it.
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
private struct AmountLineSamples: View {
    var body: some View {
        List {
            AmountLine(money: MoneyText((try? Amount(cents: 999_999_999)) ?? .zero, sign: .positive)) {
                Text(verbatim: "Entró")
            }
            AmountLine(money: MoneyText((try? Amount(cents: 1_800)) ?? .zero)) {
                Text(verbatim: "Un texto largo que no entra en una sola línea")
            }
            AmountLine(money: nil) {
                Text(verbatim: "Hoy")
            }
        }
    }
}

#Preview("Usual text") {
    AmountLineSamples()
}

#Preview("Largest text") {
    AmountLineSamples()
        .dynamicTypeSize(.accessibility5)
}
#endif
