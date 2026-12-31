extension StringProtocol {
    private static var digits: ClosedRange<UInt8> { UInt8(ascii: "0")...UInt8(ascii: "9") }

    /// The numbers of a text such as `2026-07`. Nil unless each has as many digits as `lengths` asks for.
    func numbers(separatedBy separator: Character, lengths: [Int]) -> [Int]? {
        let parts = split(separator: separator, omittingEmptySubsequences: false)
        guard parts.map(\.utf8.count) == lengths, parts.allSatisfy(\.isDigits) else { return nil }
        return parts.compactMap { Int($0) }
    }

    /// `Int` alone would also take a sign, as in `+7`.
    var isDigits: Bool {
        !isEmpty && utf8.allSatisfy { Self.digits.contains($0) }
    }
}
