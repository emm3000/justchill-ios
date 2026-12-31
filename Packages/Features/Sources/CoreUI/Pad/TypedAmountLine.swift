import CoreDomain
import SwiftUI

/// The Amount as it is being typed, or a quiet zero.
public struct TypedAmountLine: View {
    private let typedAmount: TypedAmount

    @Environment(\.colorScheme) private var colorScheme

    public init(typedAmount: TypedAmount) {
        self.typedAmount = typedAmount
    }

    public var body: some View {
        Text("\(Text(verbatim: "S/\u{00A0}").foregroundStyle(.secondary))\(digits)")
            .font(.largeTitle.bold())
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel(Text(verbatim: typedAmount.spokenText))
    }

    private var digits: Text {
        guard !typedAmount.shown.isEmpty else {
            return Text(verbatim: "0").foregroundStyle(.secondary)
        }
        // Lime over white cannot be read.
        return Text(verbatim: typedAmount.shown)
            .foregroundStyle(colorScheme == .dark ? AppColor.accent : .primary)
    }
}

#if DEBUG
#Preview("Empty") {
    TypedAmountLine(typedAmount: TypedAmount())
}

#Preview("Largest Amount, largest text") {
    var typedAmount = TypedAmount()
    for _ in 1...7 { typedAmount.enter(.nine) }
    typedAmount.enterDecimalPoint()
    for _ in 1...2 { typedAmount.enter(.nine) }
    return TypedAmountLine(typedAmount: typedAmount)
        .dynamicTypeSize(.accessibility5)
}
#endif
