import CoreTesting
import Testing

@testable import CoreDomain

/// "What the word finds" and "When a word is an Amount" in `docs/product/search.md`.
struct FilterWordTests {
    @Test(
        "each word of the examples finds its Movements",
        arguments: [
            ("taxi", ["1", "4", "6"]), ("TAXI ", ["1", "4", "6"]), ("taxi centro", []), ("cafe", ["2"]),
            ("transp", ["1", "4"]), ("viajes", []), ("yape", []), ("sin cat", []), ("18", ["2", "5"]),
            ("18.00", ["2"]), ("S/ 18", ["2", "5"]), ("s/ 18", ["2", "5"]), ("15", []), ("15.5", ["5"]), ("15.", []),
            ("3,200", ["3"]), ("3.200,00", []), ("15,5", ["5"]), ("15,50", ["5"]), ("1,5", []), ("3,200,50", []),
        ])
    func findsExamples(typed: String, ids: [String]) throws {
        let found = FoundMovements(
            by: MovementFilter(word: FilterWord(typed)), in: SearchExample.listed(try SearchExample.movements()),
            liveCategories: SearchExample.liveCategories)

        #expect(found.ids == ids)
    }

    @Test(
        "a word is an Amount only as the document reads it",
        arguments: [
            ("18", 1_800), ("s/18.5", 1_850), ("1,5", 150), ("3,200", 320_000), ("3,200,50", 320_050),
            ("1,234,567.89", 123_456_789), ("10000000000", 1_000_000_000_000), ("15.", nil), (".5", nil),
            ("3.200,00", nil), ("1.234", nil), ("S/", nil), ("-5", nil), ("١٨", nil), ("10000000000.01", nil),
            ("99999999999999999999", nil),
        ] as [(String, Int64?)])
    func readsAmount(typed: String, cents: Int64?) throws {
        #expect(try #require(FilterWord(typed)).amount?.cents == cents)
    }

    @Test(
        "a word is looked for as one piece, whatever its capitals and accents",
        arguments: [
            ("nino", "Niño", true), ("niño", "Nino", true), ("ÇA", "ça va", true),
            ("10%", "descuento 10%", true), ("10%", "descuento 10", false), ("a_b", "aXb", false),
            ("3,200", "pago 3200", true), ("3,200", "pago 3,200", true),
            ("3200", "pago 3200", true), ("3200", "pago 3,200", false),
        ])
    func looksInText(typed: String, text: String, isFound: Bool) throws {
        #expect(try #require(FilterWord(typed)).isContained(in: text) == isFound)
    }

    @Test("only spaces are no word")
    func needsText() {
        #expect(FilterWord(" \n") == nil)
    }

    @Test("a space added at the end makes the same word")
    func ignoresOuterSpaces() {
        #expect(FilterWord("taxi ") == FilterWord("taxi"))
    }
}

extension FoundMovements {
    /// In the order they are shown.
    var ids: [String] {
        months.flatMap(\.movements).map(\.movement.id.rawValue)
    }
}
