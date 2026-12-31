import CoreDomain
import CoreUI
import SwiftUI

/// The Categories that get a place on the pad, and "Más" for the rest. A tap on a Category saves.
struct CategoryGrid: View {
    let categories: [CoreDomain.Category]
    let amount: Amount
    let onTap: (CoreDomain.Category) -> Void
    let onMore: () -> Void

    /// Four to a row at the usual text size, and fewer as the text grows.
    @ScaledMetric(relativeTo: .footnote) private var smallestWidth: CGFloat = 76

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: smallestWidth), spacing: 8)], spacing: 8) {
            ForEach(categories, id: \.id) { category in
                let look = CategoryLook(iconID: category.iconID, colorID: category.colorID)
                Button {
                    onTap(category)
                } label: {
                    GridFace(name: category.name, symbolName: look?.symbolName, symbolColor: look?.color)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: category.spokenName(saving: amount)))
            }
            Button(action: onMore) {
                GridFace(name: "Más", symbolName: "ellipsis", symbolColor: .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: "Más categorías"))
        }
    }
}

private struct GridFace: View {
    let name: String
    let symbolName: String?
    let symbolColor: Color?

    /// The symbols differ in height. One height for all keeps the names of a row level.
    @ScaledMetric(relativeTo: .title3) private var iconHeight: CGFloat = 28
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text, the icon beside the name leaves room for more Categories.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 4))
    }

    var body: some View {
        layout {
            if let symbolName, let symbolColor {
                Image(systemName: symbolName)
                    .font(.title3)
                    .foregroundStyle(symbolColor)
                    .frame(height: iconHeight)
            }
            Text(verbatim: name)
                .font(.footnote)
                .multilineTextAlignment(.center)
        }
        .padding(4)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        .contentShape(.rect)
    }
}
