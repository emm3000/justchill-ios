import CoreDomain
import Testing

/// "The Amounts" in `docs/product/search.md`.
struct AmountRangeTests {
    @Test(
        "the two ends make the range of the document",
        arguments: [
            ("18", "26", "18", "26"), ("26", "18", "18", "26"), ("15,5", "15.50", "15.50", "15.50"),
            ("0", "18", "", "18"), ("", "0", "", "0"), ("10", "0", "", "10"), ("5000", "", "5000", ""),
            ("0", "0", "", "0"), (".", "18", "", "18"), ("", ".", "", "0"),
        ])
    func ordersEnds(from: String, to: String, lower: String, upper: String) throws {
        let range = try #require(try range(from, to))

        #expect(TypedRangeEnd(range.lower).text == lower)
        #expect(TypedRangeEnd(range.upper).text == upper)
    }

    @Test("with nothing to hold back there is no range", arguments: [("", ""), ("0", ""), (".", "")])
    func isOff(from: String, to: String) throws {
        #expect(try range(from, to) == nil)
    }

    @Test(
        "a field takes only what is part of an Amount",
        arguments: [
            ("12.34", "12.34", 1_234), ("10,5", "10,5", 1_050), ("1,23", "1,23", 123),
            ("9999999.99", "9999999.99", 999_999_999),
            (" S/ 12.50 ", "12.50", 1_250), ("s/8", "8", 800), (".", ".", 0), (".5", ".5", 50), ("", "", nil),
        ] as [(String, String, Int64?)])
    func takesText(typed: String, text: String, cents: Int64?) throws {
        let end = try #require(TypedRangeEnd(typed))

        #expect(end.text == text)
        #expect(end.amount?.cents == cents)
    }

    @Test(
        "a field refuses what does not fit",
        arguments: ["12.345", "1,234", "1.234", "12345678", "1.2.3", "1,2.", "-5", "doce", "١٢", "1 2"])
    func refusesText(typed: String) {
        #expect(TypedRangeEnd(typed) == nil)
    }

    private func range(_ from: String, _ to: String) throws -> AmountRange? {
        AmountRange(from: try #require(TypedRangeEnd(from)).amount, to: try #require(TypedRangeEnd(to)).amount)
    }
}
