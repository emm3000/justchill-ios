import CoreUI
import SwiftUI

/// The drawing of the app's mark: a month line that goes up to its dot. Provisional, until the final icon exists.
struct AppMark: View {
    private static let side: CGFloat = 112
    private static let dotRadius: CGFloat = 8
    /// From the bottom left corner of the tile to the top right one, from 0 to 1.
    private static let line: [UnitPoint] = [
        UnitPoint(x: 0.2, y: 0.24), UnitPoint(x: 0.34, y: 0.24), UnitPoint(x: 0.44, y: 0.42),
        UnitPoint(x: 0.56, y: 0.42), UnitPoint(x: 0.76, y: 0.72),
    ]

    var body: some View {
        Canvas { context, size in
            let points = Self.line.map { CGPoint(x: size.width * $0.x, y: size.height * (1 - $0.y)) }
            context.stroke(
                Path { $0.addLines(points) }, with: .color(AppColor.onAccent),
                style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            let end = points[points.count - 1]
            let dot = CGRect(origin: end, size: .zero).insetBy(dx: -Self.dotRadius, dy: -Self.dotRadius)
            context.fill(Path(ellipseIn: dot), with: .color(AppColor.onAccent))
        }
        .frame(width: Self.side, height: Self.side)
        .background(AppColor.accent, in: .rect(cornerRadius: 28))
    }
}

#if DEBUG
#Preview("Dark") {
    AppMark()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    AppMark()
        .preferredColorScheme(.light)
}
#endif
