import Charts
import SwiftUI

extension ChartContent {
    /// How a limit is drawn, over whatever it crosses. The dots could not be seen over a white or a lime bar, so under
    /// them the bar is cut with the colour of what is behind the chart.
    @ChartContentBuilder
    public func limitLine(cuttingWith background: Color = Color(.secondarySystemGroupedBackground)) -> some ChartContent
    {
        foregroundStyle(background)
            .lineStyle(StrokeStyle(lineWidth: 6))
        // In a chart `.primary` alone is the chart's own blue.
        foregroundStyle(Color.primary)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 4]))
    }
}
