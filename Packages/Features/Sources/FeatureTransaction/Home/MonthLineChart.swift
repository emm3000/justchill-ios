import Charts
import CoreDomain
import CoreUI
import SwiftUI

/// What was spent day by day, with its limit or the Month before. VoiceOver reads it in one stop.
struct MonthLineChart: View {
    private static let chartHeight: CGFloat = 120
    private static let firstDayText = "Tu línea empieza aquí"
    private static let dotSize: CGFloat = 10
    /// Around the dot, where the line stops.
    private static let gap: CGFloat = 4

    let line: MonthLine
    let answer: MonthAnswer
    let today: Day

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let name = text.referenceName { referenceName(name) }
            // Beside the dot it would not fit.
            if line.isFirstDay, dynamicTypeSize.isAccessibilitySize { Text(verbatim: Self.firstDayText) }
            chart
                .frame(height: Self.chartHeight)
            HStack {
                Text(verbatim: text.ends.first)
                Spacer()
                Text(verbatim: text.ends.last)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text.spokenText))
    }

    private var text: MonthLineText {
        MonthLineText(line: line, answer: answer, today: today)
    }

    private var chart: some View {
        let shape = MonthLineShape(line)
        return Chart {
            path(shape.monthBefore, name: "Mes anterior", width: 2)
                .foregroundStyle(Color.secondary)
            if let limitHeight = shape.limitHeight {
                RuleMark(y: .value("Límite", limitHeight))
                    .limitLine(cuttingWith: background)
            }
            if hasEdge {
                path(shape.line + shape.partOverLimit, name: "Borde", width: 5)
                    .foregroundStyle(Color.primary)
            }
            path(shape.line, name: "Mes", width: 3)
                .foregroundStyle(lineColor)
            path(shape.partOverLimit, name: "Sobre el límite", width: 3)
                .foregroundStyle(AppColor.attention)
            dot(at: shape.dot, size: Self.dotSize + 2 * Self.gap)
                .foregroundStyle(background)
            if hasEdge {
                dot(at: shape.dot, size: Self.dotSize + 2)
                    .foregroundStyle(Color.primary)
            }
            dot(at: shape.dot, size: Self.dotSize)
                .foregroundStyle(line.isOverLimit && !line.isClosed ? AppColor.attention : lineColor)
                .annotation(
                    position: .top, spacing: Self.gap,
                    overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))
                ) {
                    if line.isFirstDay, !dynamicTypeSize.isAccessibilitySize { Text(verbatim: Self.firstDayText) }
                }
        }
        .chartXScale(domain: 0...1, range: .plotDimension(padding: Self.dotSize))
        .chartYScale(domain: 0...1, range: .plotDimension(padding: Self.dotSize))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
    }

    private func referenceName(_ name: String) -> some View {
        HStack(spacing: 8) {
            sample
            Text(verbatim: name)
        }
    }

    /// The same stroke as the one it names.
    private var sample: some View {
        Chart {
            if case .limit = line.reference {
                RuleMark(y: .value("Límite", 0.5))
                    .limitLine(cuttingWith: background)
            } else {
                RuleMark(y: .value("Mes anterior", 0.5))
                    .foregroundStyle(Color.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 2))
            }
        }
        .chartYScale(domain: 0...1)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(width: 24, height: 8)
    }

    private func path(_ points: [MonthLineShape.Point], name: String, width: CGFloat) -> some ChartContent {
        ForEach(points, id: \.self) { point in
            LineMark(x: .value("Día", point.x), y: .value("Gasto", point.y), series: .value("Línea", name))
                .lineStyle(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    private func dot(at point: MonthLineShape.Point, size: CGFloat) -> some ChartContent {
        PointMark(x: .value("Día", point.x), y: .value("Gasto", point.y))
            .symbol(.circle)
            .symbolSize(CGSize(width: size, height: size))
    }

    private var lineColor: Color {
        line.isClosed ? .primary : AppColor.accent
    }

    /// Lime over white cannot be seen without one.
    private var hasEdge: Bool {
        colorScheme == .light && !line.isClosed
    }

    private var background: Color {
        Color(.systemGroupedBackground)
    }
}

#if DEBUG
private struct MonthLineSample: View {
    var movements = PreviewLedger.spends
    var month = PreviewLedger.today.month
    var limitCents: Int64?
    /// The day of the first Movement of the ledger. An old one makes the sentence compare.
    var first: Day?

    var body: some View {
        let today = PreviewLedger.today
        let ledger = PreviewLedger.ledger(movements, month: month, first: first, limitCents: limitCents)
        List {
            if let line = ledger.line(on: today), let answer = ledger.answer(on: today) {
                MonthLineChart(line: line, answer: answer, today: today)
                    .listRowBackground(Color.clear)
            }
        }
    }
}

#Preview("Under the limit") {
    MonthLineSample(limitCents: 180_000)
}

#Preview("Over the limit") {
    MonthLineSample(limitCents: 20_000)
}

#Preview("With the Month before") {
    MonthLineSample()
}

#Preview("Closed Month") {
    MonthLineSample(month: PreviewLedger.today.month.previous, limitCents: 8_000)
}

#Preview("First day") {
    MonthLineSample(movements: Array(PreviewLedger.spends.prefix(2)), first: PreviewLedger.today)
}

#Preview("Over the limit, light") {
    MonthLineSample(limitCents: 20_000)
        .preferredColorScheme(.light)
}

#Preview("Largest text") {
    MonthLineSample(limitCents: 180_000)
        .dynamicTypeSize(.accessibility5)
}

#Preview("First day, largest text") {
    MonthLineSample(movements: Array(PreviewLedger.spends.prefix(2)), first: PreviewLedger.today)
        .dynamicTypeSize(.accessibility5)
}
#endif
