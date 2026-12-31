import SwiftUI

public struct FigureView: View {
    private let figure: FigureText

    public init(figure: FigureText) {
        self.figure = figure
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let money = figure.money {
                titleOverMoney
                Text(verbatim: money.text)
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .accessibilityLabel(Text(verbatim: money.spokenText))
            } else {
                Text(verbatim: figure.title)
                    .font(.title.bold())
            }
            if let detail = figure.detail {
                Text(verbatim: detail)
                    .foregroundStyle(.secondary)
            }
        }
        // A row can offer less height than the text needs, and the detail would be cut to one line.
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var titleOverMoney: some View {
        HStack(spacing: 4) {
            // Without it only the colour would say that the Month is over its limit.
            if figure.needsAttention {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
            }
            Text(verbatim: figure.title)
        }
        .foregroundStyle(figure.needsAttention ? AppColor.attention : .secondary)
    }
}
