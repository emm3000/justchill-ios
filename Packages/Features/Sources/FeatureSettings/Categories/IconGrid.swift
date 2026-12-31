import CoreDomain
import CoreUI
import SwiftUI

/// The icons a Category can have. A tap picks one, which is drawn in the colour of the Category.
struct IconGrid: View {
    let icons: [CategoryIcon]
    let pickedID: String
    let colorID: String
    let onPick: (CategoryIcon) -> Void

    @ScaledMetric(relativeTo: .title3) private var cellSize: CGFloat = 48

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: cellSize), spacing: 8)], spacing: 8) {
            ForEach(icons, id: \.id) { icon in
                let look = CategoryLook(iconID: icon.id, colorID: colorID)
                let isPicked = icon.id == pickedID
                Button {
                    onPick(icon)
                } label: {
                    Image(systemName: look.symbolName)
                        .font(.title3)
                        .foregroundStyle(isPicked ? look.color : .secondary)
                        .frame(maxWidth: .infinity, minHeight: cellSize)
                        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
                        .overlay {
                            if isPicked { RoundedRectangle(cornerRadius: 12).strokeBorder(.primary, lineWidth: 2) }
                        }
                        .contentShape(.rect)
                }
                // In a row of a form, any other style makes one button of the whole row.
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: icon.name))
                .accessibilityAddTraits(isPicked ? .isSelected : [])
            }
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    Form { IconGrid(icons: CategoryIcon.all, pickedID: "pets", colorID: "teal") { _ in } }
}

#Preview("Largest text") {
    Form { IconGrid(icons: CategoryIcon.all, pickedID: "pets", colorID: "teal") { _ in } }
        .dynamicTypeSize(.accessibility5)
}
#endif
