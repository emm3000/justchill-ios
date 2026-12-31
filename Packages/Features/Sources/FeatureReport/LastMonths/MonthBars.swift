import CoreDomain

/// How tall the bars of the last Months and the lines of their limits are, from 0 to 1.
struct MonthBars: Equatable {
    /// One dotted line, over neighbouring Months with the same limit.
    struct LimitLine: Equatable {
        /// Where those Months are, counted from 0.
        let places: ClosedRange<Int>
        let height: Double
    }

    /// One for each Month. The tallest thing, bar or limit, is 1.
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
