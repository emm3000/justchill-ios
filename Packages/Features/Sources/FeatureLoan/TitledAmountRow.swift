import CoreUI
import SwiftUI

/// A title, a line under it, and an Amount when there is one.
struct TitledAmountRow: View {
    let title: String
    let line: String?
    let money: MoneyText?

    var body: some View {
        AmountLine(money: money) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                if let line {
                    Text(verbatim: line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
