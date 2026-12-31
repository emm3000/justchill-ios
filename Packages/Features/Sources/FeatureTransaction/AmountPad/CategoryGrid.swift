import CoreDomain
import CoreUI
import SwiftUI

/// The Categories that get a place on the pad. A tap on one saves.
struct CategoryGrid: View {
    let categories: [CoreDomain.Category]
    let amount: Amount
    let onTap: (CoreDomain.Category) -> Void

    /// Four to a row at the usual text size, and fewer as the text grows.
    @ScaledMetric(relativeTo: .footnote) private var smallestWidth: CGFloat = 76

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: smallestWidth), spacing: 8)], spacing: 8) {
            ForEach(categories, id: \.id) { category in
                Button {
                    onTap(category)
                } label: {
                    CategoryFace(category: category)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: spokenName(of: category)))
            }
        }
    }

    private func spokenName(of category: CoreDomain.Category) -> String {
        guard amount > .zero else { return category.name }
        return "Guardar \(MoneyText(amount).text) en \(category.name)"
    }
}

private struct CategoryFace: View {
    let category: CoreDomain.Category

    /// The symbols differ in height. One height for all keeps the names of a row level.
    @ScaledMetric(relativeTo: .title3) private var iconHeight: CGFloat = 28
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text, the icon beside the name leaves room for more Categories.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 4))
    }

    var body: some View {
        layout {
            if let look = CategoryLook(iconID: category.iconID, colorID: category.colorID) {
                Image(systemName: look.symbolName)
                    .font(.title3)
                    .foregroundStyle(look.color)
                    .frame(height: iconHeight)
            }
            Text(verbatim: category.name)
                .font(.footnote)
                .multilineTextAlignment(.center)
        }
        .padding(4)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        .contentShape(.rect)
    }
}
