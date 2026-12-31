import CoreUI
import SwiftUI

/// An icon, a name, and how many Movements it has. VoiceOver reads it as one stop.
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
