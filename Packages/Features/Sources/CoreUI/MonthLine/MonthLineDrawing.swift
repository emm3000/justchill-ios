import CoreDomain
import SwiftUI

/// The strokes and the dot of a month line, with no words but the name of the dot.
struct MonthLineDrawing: View {
    private static let dotRadius: CGFloat = 5
    /// Around the dot, where the line stops.
    private static let gap: CGFloat = 4
    /// The dots that a limit has in Resumen too.
    static let limitStroke = StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 4])

    let line: MonthLine
    let dotName: String?

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Canvas { context, size in
            let shape = MonthLineShape(line)
            // The dot is never cut, wherever it is.
            let inside = CGRect(origin: .zero, size: size).insetBy(dx: Self.dotRadius + 1, dy: Self.dotRadius + 1)
            let dot = shape.dot.place(in: inside)
            let limitY = shape.limitHeight.map { MonthLineShape.Point(x: 0, y: $0).place(in: inside).y }

            context.drawLayer { lines in
                // A hole around the dot, so it is seen over any line.
                lines.clip(to: Path(ellipseIn: circle(at: dot, radius: Self.dotRadius + Self.gap)), options: .inverse)
                lines.stroke(path(shape.monthBefore, in: inside), with: .color(.secondary), style: Self.stroke(2))
                if let limitY {
                    let limit = Path { path in
                        path.move(to: CGPoint(x: 1, y: limitY))
                        path.addLine(to: CGPoint(x: size.width - 1, y: limitY))
                    }
                    lines.stroke(limit, with: .color(.primary), style: Self.limitStroke)
                }
                let line = path(shape.line, in: inside)
                let partOverLimit = path(shape.partOverLimit, in: inside)
                if hasEdge {
                    lines.stroke(line, with: .color(.primary), style: Self.stroke(5))
                    lines.stroke(partOverLimit, with: .color(.primary), style: Self.stroke(5))
                }
                lines.stroke(line, with: .color(lineColor), style: Self.stroke(3))
                lines.stroke(partOverLimit, with: .color(AppColor.attention), style: Self.stroke(3))
            }

            if hasEdge {
                context.fill(Path(ellipseIn: circle(at: dot, radius: Self.dotRadius + 1)), with: .color(.primary))
            }
            context.fill(Path(ellipseIn: circle(at: dot, radius: Self.dotRadius)), with: .color(dotColor))
            if let dotName { draw(dotName, beside: dot, limitY: limitY, in: context, size: size) }
        }
    }

    static func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    /// Centred over the dot, or under it when a limit leaves no room above, but never past the edges.
    private func draw(
        _ name: String, beside dot: CGPoint, limitY: CGFloat?, in context: GraphicsContext, size: CGSize
    ) {
        let text = context.resolve(Text(verbatim: name).font(.caption).foregroundStyle(.secondary))
        let textSize = text.measure(in: size)
        let x = min(max(dot.x - textSize.width / 2, 0), size.width - textSize.width)
        let distance = Self.dotRadius + Self.gap
        // The dots of a limit over the dot do not run through the words.
        let top = limitY.map { $0 < dot.y ? $0 + Self.gap : 0 } ?? 0
        let hasRoomAbove = dot.y - distance - textSize.height >= top
        context.draw(
            text,
            at: CGPoint(x: x, y: hasRoomAbove ? dot.y - distance : dot.y + distance),
            anchor: hasRoomAbove ? .bottomLeading : .topLeading)
    }

    private func path(_ points: [MonthLineShape.Point], in rect: CGRect) -> Path {
        Path { $0.addLines(points.map { $0.place(in: rect) }) }
    }

    private func circle(at center: CGPoint, radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    private var lineColor: Color {
        line.isClosed ? .primary : AppColor.accent
    }

    private var dotColor: Color {
        line.needsAttention ? AppColor.attention : lineColor
    }

    /// Lime over white cannot be seen without one.
    private var hasEdge: Bool {
        colorScheme == .light && !line.isClosed
    }
}

extension MonthLineShape.Point {
    fileprivate func place(in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + rect.width * x, y: rect.maxY - rect.height * y)
    }
}
