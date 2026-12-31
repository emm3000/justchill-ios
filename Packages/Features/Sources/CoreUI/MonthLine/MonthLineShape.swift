import CoreDomain

struct MonthLineShape: Equatable {
    struct Point: Hashable {
        let x: Double
        let y: Double
    }

    let line: [Point]
    let partOverLimit: [Point]
    let dot: Point
    let monthBefore: [Point]
    let limitHeight: Double?

    init(_ monthLine: MonthLine) {
        let days = Double(monthLine.month.length)
        func height(_ amount: Amount) -> Double {
            monthLine.top > .zero ? Double(amount.cents) / Double(monthLine.top.cents) : 0
        }
        func points(_ runningSpend: [Amount]) -> [Point] {
            [Point(x: 0, y: 0)]
                + runningSpend.enumerated().map { Point(x: Double($0.offset + 1) / days, y: height($0.element)) }
        }

        let drawn = points(monthLine.runningSpend)
        dot = drawn[drawn.count - 1]
        switch monthLine.reference {
        case .limit(let limit):
            limitHeight = height(limit)
            monthBefore = []
        case .monthBefore(let runningSpend):
            limitHeight = nil
            monthBefore = points(runningSpend)
        case nil:
            limitHeight = nil
            monthBefore = []
        }

        guard !monthLine.isFirstDay else {
            line = []
            partOverLimit = []
            return
        }
        guard !monthLine.isClosed, let limitHeight, let firstOver = drawn.firstIndex(where: { $0.y > limitHeight })
        else {
            line = drawn
            partOverLimit = []
            return
        }
        let crossing = Point(at: limitHeight, from: drawn[firstOver - 1], to: drawn[firstOver])
        line = drawn[..<firstOver] + [crossing]
        partOverLimit = [crossing] + drawn[firstOver...]
    }
}

extension MonthLineShape.Point {
    fileprivate init(at height: Double, from start: Self, to end: Self) {
        let part = (height - start.y) / (end.y - start.y)
        self.init(x: start.x + (end.x - start.x) * part, y: height)
    }
}
