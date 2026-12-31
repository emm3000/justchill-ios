import SwiftUI

/// The keys that type an amount. It says which key was pressed and knows nothing about the amount.
public struct AmountKeypad: View {
    private static let smallestKeySide: CGFloat = 44
    private static let keySpacing: CGFloat = 8

    private let hasDecimalPoint: Bool
    private let onKey: (AmountKeypadKey) -> Void
    private let onClear: () -> Void

    /// Without the decimal point its place stays empty. `onClear` is what holding delete asks for.
    public init(
        hasDecimalPoint: Bool = true,
        onKey: @escaping (AmountKeypadKey) -> Void,
        onClear: @escaping () -> Void
    ) {
        self.hasDecimalPoint = hasDecimalPoint
        self.onKey = onKey
        self.onClear = onClear
    }

    public var body: some View {
        Grid(horizontalSpacing: Self.keySpacing, verticalSpacing: Self.keySpacing) {
            ForEach(AmountKeypadKey.rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { key in
                        switch key {
                        case .digit: button(for: key)
                        case .decimalPoint: decimalPointPlace
                        case .delete: deleteButton
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var decimalPointPlace: some View {
        if hasDecimalPoint {
            button(for: .decimalPoint)
        } else {
            Color.clear
                .gridCellUnsizedAxes(.vertical)
        }
    }

    private var deleteButton: some View {
        button(for: .delete)
            // High priority, so that lifting the finger after a hold does not also delete.
            .highPriorityGesture(LongPressGesture().onEnded { _ in onClear() })
            .accessibilityAction(named: Text(verbatim: "Borrar todo"), onClear)
    }

    func button(for key: AmountKeypadKey) -> some View {
        Button {
            onKey(key)
        } label: {
            face(of: key)
                .font(.title)
                .frame(maxWidth: .infinity, minHeight: Self.smallestKeySide)
                .frame(minWidth: Self.smallestKeySide)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: key.accessibilityLabel))
    }

    @ViewBuilder
    private func face(of key: AmountKeypadKey) -> some View {
        switch key {
        case .digit(let digit): Text(verbatim: String(digit.rawValue))
        case .decimalPoint: Text(verbatim: ".")
        case .delete: Image(systemName: "delete.left")
        }
    }
}

#if DEBUG
#Preview("Normal") {
    AmountKeypad(onKey: { _ in }, onClear: {})
        .padding()
}

#Preview("Without the decimal point") {
    AmountKeypad(hasDecimalPoint: false, onKey: { _ in }, onClear: {})
        .padding()
}

#Preview("Disabled") {
    AmountKeypad(onKey: { _ in }, onClear: {})
        .disabled(true)
        .padding()
}

#Preview("Largest text") {
    AmountKeypad(onKey: { _ in }, onClear: {})
        .padding()
        .dynamicTypeSize(.accessibility5)
}
#endif
