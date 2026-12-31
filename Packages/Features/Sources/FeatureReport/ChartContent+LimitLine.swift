import Charts
import SwiftUI

extension ChartContent {
    /// How a limit is drawn, over a bar that lies and over one that stands. The dots could not be seen over a white
    /// or a lime bar, so under them the bar is cut with the colour of its row.
    @ChartContentBuilder
    func limitLine() -> some ChartContent {
        foregroundStyle(Color(.secondarySystemGroupedBackground))
            .lineStyle(StrokeStyle(lineWidth: 6))
        // In a chart `.primary` alone is the chart's own blue.
        foregroundStyle(Color.primary)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 4]))
    }
}
