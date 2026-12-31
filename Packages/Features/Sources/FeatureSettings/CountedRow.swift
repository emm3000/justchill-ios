import CoreUI
import SwiftUI

struct CountedRow: View {
    let symbolName: String
    let color: Color
    let name: String
    let movements: Int

    var body: some View {
        IconRow(symbolName: symbolName, color: color) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: name)
                Text(verbatim: countText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(name), \(countText)"))
    }

    private var countText: String {
        MovementCountText(movements).text
    }
}
