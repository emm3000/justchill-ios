import SwiftUI

/// The answer at the top of a page, which VoiceOver reads in one stop.
public struct FigureView: View {
    private let figure: FigureText

    public init(figure: FigureText) {
        self.figure = figure
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let money = figure.money {
                Text(verbatim: figure.title)
                    .foregroundStyle(.secondary)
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
        .accessibilityElement(children: .combine)
    }
}
