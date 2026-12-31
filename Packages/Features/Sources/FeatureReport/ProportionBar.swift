import Charts
import SwiftUI

struct ProportionBar: View {
    private static let thickness: CGFloat = 8

    let length: Double
    let color: Color
    var limit: Double?

    var body: some View {
        Chart {
            if length > 0 {
                RectangleMark(
                    xStart: .value("Inicio", 0), xEnd: .value("Largo", length),
                    yStart: .value("Base", 0), yEnd: .value("Alto", 1)
                )
                .foregroundStyle(color)
                .cornerRadius(Self.thickness / 2)
            }
            if let limit {
                RuleMark(x: .value("Límite", limit))
                    .limitLine()
            }
        }
        .chartXScale(domain: 0...1)
        .chartYScale(domain: 0...1)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: limit == nil ? Self.thickness : Self.thickness * 2)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 16) {
        ProportionBar(length: 1, color: .orange)
        ProportionBar(length: 0.03, color: .blue)
        ProportionBar(length: 0, color: .blue)
        ProportionBar(length: 0.6, color: .secondary, limit: 0.8)
        ProportionBar(length: 0.6, color: .secondary, limit: 1)
    }
    .padding()
}
#endif
