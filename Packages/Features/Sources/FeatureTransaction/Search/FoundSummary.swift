import CoreDomain
import CoreUI
import SwiftUI

/// How many Movements were found and how much they add up to.
struct FoundSummary: View {
    let found: FoundMovements

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(found.summaryLines, id: \.label, content: line)
            if let leftOutText = found.leftOutText {
                Text(verbatim: leftOutText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: found.spokenSummary))
    }

    private func line(_ line: FoundMovements.SummaryLine) -> some View {
        Group {
            if let money = line.money {
                Text("\(line.label) \(Text(verbatim: money.text).foregroundStyle(money.sign.tint))")
            } else {
                Text(verbatim: line.label)
            }
        }
        .font(.headline)
        .monospacedDigit()
    }
}
