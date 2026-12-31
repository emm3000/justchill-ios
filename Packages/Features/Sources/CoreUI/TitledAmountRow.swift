import SwiftUI

/// A title, a line under it, and an Amount when there is one.
public struct TitledAmountRow: View {
    private let title: String
    private let line: String?
    private let money: MoneyText?

    public init(title: String, line: String?, money: MoneyText?) {
        self.title = title
        self.line = line
        self.money = money
    }

    public var body: some View {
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
