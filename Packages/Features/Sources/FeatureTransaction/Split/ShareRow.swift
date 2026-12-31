import CoreDomain
import CoreUI
import SwiftUI

struct ShareRow: View {
    let share: Share
    let onChange: () -> Void
    let onRemove: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    var body: some View {
        HStack(spacing: 12) {
            layout {
                Text(verbatim: share.person.name)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // The button beside it says the name.
                    .accessibilityHidden(true)
                Button(action: onChange) {
                    Text(verbatim: amount)
                        .monospacedDigit()
                        .underline()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .layoutPriority(1)
                .accessibilityLabel(Text(verbatim: "\(amount), cambiar la parte de \(share.person.name)"))
            }
            Button(action: onRemove) {
                Image(systemName: "minus.circle")
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel(Text(verbatim: "Quitar a \(share.person.name)"))
        }
        // Without this style a tap anywhere on the row would press both.
        .buttonStyle(.borderless)
    }

    private var amount: String {
        MoneyText(share.amount).text
    }
}
