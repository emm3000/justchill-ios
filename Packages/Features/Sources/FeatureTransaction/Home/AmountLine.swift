import CoreDomain
import CoreUI
import SwiftUI

/// A line that ends in an Amount, when it has one.
struct AmountLine<Label: View>: View {
    let money: MoneyText?
    @ViewBuilder let label: Label

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text the Amount goes below, where a long one has the whole width.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    var body: some View {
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
