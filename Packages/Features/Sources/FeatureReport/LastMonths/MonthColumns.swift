import Charts
import CoreDomain
import CoreUI
import SwiftUI

/// The last Months side by side: a standing bar, and under it the short name and the whole soles.
struct MonthColumns: View {
    private static let chartHeight: CGFloat = 140
    /// How much of its place a bar takes to each side of the middle.
    private static let halfBar = 0.3
    /// Half of the thickness of a limit line, so that the highest one is not cut.
    private static let roomAbove: CGFloat = 1

    let months: [PastMonth]
    /// The colour of the last one, which is the Month shown.
    let shownColor: Color

    var body: some View {
        VStack(spacing: 8) {
            // The chart takes the width of the names, which decide whether the columns fit.
            Color.clear
                .frame(height: Self.chartHeight)
                .overlay { chart }
                .accessibilityHidden(true)
            HStack(alignment: .top, spacing: 0) {
                ForEach(months, id: \.month, content: name)
            }
        }
        .padding(.vertical, 8)
    }

    private var chart: some View {
        let bars = MonthBars(months)
        return Chart {
            ForEach(bars.heights.indices, id: \.self) { place in
                if bars.heights[place] > 0 {
                    RectangleMark(
                        xStart: .value("Inicio", Double(place) - Self.halfBar),
                        xEnd: .value("Fin", Double(place) + Self.halfBar),
                        yStart: .value("Base", 0),
                        yEnd: .value("Gasto", bars.heights[place])
                    )
                    .foregroundStyle(place == months.count - 1 ? shownColor : .secondary)
                    .cornerRadius(4)
                }
            }
            ForEach(bars.limitLines, id: \.places) { line in
                RuleMark(
                    xStart: .value("Inicio", Double(line.places.lowerBound) - 0.5),
                    xEnd: .value("Fin", Double(line.places.upperBound) + 0.5),
                    y: .value("Límite", line.height)
                )
                .limitLine()
            }
        }
        .chartXScale(domain: -0.5...Double(months.count) - 0.5)
        .chartYScale(domain: 0...1, range: .plotDimension(startPadding: 0, endPadding: Self.roomAbove))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
    }

    private func name(of past: PastMonth) -> some View {
        ZStack(alignment: .top) {
            // Every column asks for the width of the widest in bold, as the Month shown is, so that none is cut.
            ForEach(months, id: \.month) { text(of: $0).fontWeight(.bold).hidden() }
            text(of: past)
                .fontWeight(past.month == months.last?.month ? .bold : .regular)
        }
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: past.spokenText))
    }

    private func text(of past: PastMonth) -> some View {
        VStack(spacing: 4) {
            Text(verbatim: past.shortName)
            Text(verbatim: past.solesUnderBar)
                .monospacedDigit()
        }
        .font(.caption)
        .lineLimit(1)
    }
}
