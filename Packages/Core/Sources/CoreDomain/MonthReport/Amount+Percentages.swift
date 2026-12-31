extension [Amount] {
    var percentages: [Int] {
        let whole = reduce(Int128(0)) { $0 + Int128($1.cents) }
        guard whole > 0 else { return map { _ in 0 } }
        let hundredfold = map { Int128($0.cents) * 100 }
        var shares = hundredfold.map { Int($0 / whole) }
        let droppedFractions = hundredfold.map { $0 % whole }
        let largestDroppedFirst = indices.sorted { first, second in
            if droppedFractions[first] != droppedFractions[second] {
                return droppedFractions[first] > droppedFractions[second]
            }
            return first < second
        }
        for index in largestDroppedFirst.prefix(100 - shares.reduce(0, +)) {
            shares[index] += 1
        }
        return shares
    }
}
