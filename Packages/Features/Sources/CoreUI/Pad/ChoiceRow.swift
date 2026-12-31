import SwiftUI

/// One of the values a sheet offers, with a mark on the one that is picked.
public struct ChoiceRow: View {
    private let name: String
    private let isPicked: Bool
    private let onPick: () -> Void

    public init(_ name: String, isPicked: Bool, onPick: @escaping () -> Void) {
        self.name = name
        self.isPicked = isPicked
        self.onPick = onPick
    }

    public var body: some View {
        Button(action: onPick) {
            HStack {
                Text(verbatim: name)
                    .foregroundStyle(.primary)
                Spacer()
                if isPicked {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

#if DEBUG
#Preview {
    List {
        ChoiceRow("Efectivo", isPicked: true) {}
        ChoiceRow("Transferencia", isPicked: false) {}
    }
    .neutralTint()
}
#endif
