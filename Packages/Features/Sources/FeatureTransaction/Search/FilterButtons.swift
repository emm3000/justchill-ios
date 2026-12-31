import CoreDomain
import CoreUI
import SwiftUI

/// "Categoría" and "Monto". While one is on, it looks chosen and says by what.
struct FilterButtons: View {
    let chosenCategories: [CoreDomain.Category]
    let amounts: AmountRange?
    let onOpenCategories: () -> Void
    let onOpenAmounts: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text one goes under the other, so none is cut.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
    }

    var body: some View {
        layout {
            FilterButton(
                name: "Categoría", value: ChosenCategoriesText(chosenCategories)?.text, onOpen: onOpenCategories)
            FilterButton(name: "Monto", value: amounts?.filterText, onOpen: onOpenAmounts)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
}

private struct FilterButton: View {
    let name: String
    /// Nil while it is off.
    let value: String?
    let onOpen: () -> Void

    var body: some View {
        button
            .buttonBorderShape(.capsule)
            // The regular size is less than the 44 points a tap needs.
            .controlSize(.large)
            .accessibilityLabel(Text(verbatim: value.map { "\(name): \($0)" } ?? name))
    }

    @ViewBuilder
    private var button: some View {
        if let value {
            Button(action: onOpen) {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark")
                    label(value)
                }
                .fontWeight(.semibold)
                .foregroundStyle(AppColor.onAccent)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColor.accent)
        } else {
            Button(action: onOpen) { label(name) }
                .buttonStyle(.bordered)
                .neutralTint()
        }
    }

    private func label(_ text: String) -> some View {
        HStack(spacing: 4) {
            Text(verbatim: text)
            Image(systemName: "chevron.down")
                .imageScale(.small)
        }
    }
}

#if DEBUG
import CoreTesting

private struct FilterButtonsSamples: View {
    private let ten = TypedRangeEnd("10")?.amount
    private let fifty = TypedRangeEnd("50")?.amount

    var body: some View {
        VStack(spacing: 16) {
            FilterButtons(chosenCategories: [], amounts: nil, onOpenCategories: {}, onOpenAmounts: {})
            FilterButtons(
                chosenCategories: [SearchExample.transport], amounts: AmountRange(from: ten, to: fifty),
                onOpenCategories: {}, onOpenAmounts: {})
        }
    }
}

#Preview("Usual text") {
    FilterButtonsSamples()
}

#Preview("Largest text") {
    FilterButtonsSamples()
        .dynamicTypeSize(.accessibility5)
}
#endif
