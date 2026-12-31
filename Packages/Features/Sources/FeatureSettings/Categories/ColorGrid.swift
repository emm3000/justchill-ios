import CoreDomain
import CoreUI
import SwiftUI

/// The ten colours a Category can have. A tap picks one.
struct ColorGrid: View {
    let pickedID: String
    let onPick: (CategoryColor) -> Void

    @ScaledMetric private var circleSize: CGFloat = 28

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: circleSize + 24), spacing: 4)], spacing: 4) {
            ForEach(CategoryColor.allCases, id: \.self) { color in
                let isPicked = color.rawValue == pickedID
                Button {
                    onPick(color)
                } label: {
                    Circle()
                        .fill(CategoryLook.color(of: color))
                        .frame(width: circleSize, height: circleSize)
                        .padding(5)
                        .overlay {
                            if isPicked { Circle().strokeBorder(.primary, lineWidth: 2) }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                // In a row of a form, any other style makes one button of the whole row.
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: color.name))
                .accessibilityAddTraits(isPicked ? .isSelected : [])
            }
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    Form { ColorGrid(pickedID: "teal") { _ in } }
}

#Preview("Largest text") {
    Form { ColorGrid(pickedID: "teal") { _ in } }
        .dynamicTypeSize(.accessibility5)
}
#endif
