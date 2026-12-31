import CoreDomain
import CoreUI
import SwiftUI

/// One Movement in a day's list. Its words are in `ListedMovement+RowText.swift`.
struct MovementRow: View {
    let listed: ListedMovement

    /// The symbols differ in width. One width for all keeps the titles in line.
    @ScaledMetric private var iconWidth: CGFloat = 28
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text, an icon beside the title would leave too little width for a word.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    var body: some View {
        AmountLine(money: listed.money) {
            layout {
                Image(systemName: look.symbolName)
                    .foregroundStyle(look.color)
                    .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : iconWidth)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: listed.title)
                    if let secondLine = listed.secondLine {
                        Text(verbatim: secondLine)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: listed.spokenText))
    }

    private var look: CategoryLook {
        listed.category.flatMap { CategoryLook(iconID: $0.iconID, colorID: $0.colorID) } ?? .noCategory
    }
}
