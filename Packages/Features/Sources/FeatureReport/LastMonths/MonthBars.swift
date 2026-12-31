import CoreDomain

struct MonthBars: Equatable {
    struct LimitLine: Equatable {
        let places: ClosedRange<Int>
        let height: Double
    }

    let heights: [Double]
    let limitLines: [LimitLine]

    init(_ months: [PastMonth]) {
        let tallest = (months.map(\.spend) + months.compactMap(\.limit)).max() ?? .zero
        heights = months.map { $0.spend.barLength(outOf: tallest) }
        limitLines = months.indices.reduce(into: []) { lines, place in
            guard let limit = months[place].limit else { return }
            if let line = lines.last, place > 0, months[place - 1].limit == limit {
                lines[lines.count - 1] = LimitLine(places: line.places.lowerBound...place, height: line.height)
            } else {
                lines.append(LimitLine(places: place...place, height: limit.fraction(of: tallest)))
            }
        }
    }
}
