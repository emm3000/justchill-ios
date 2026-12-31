import CoreDomain
import CoreUI
import Testing

/// "Under a day" in `docs/product/home.md`.
struct ShortAmountTextTests {
    @Test("an Amount under one sol is only said to be less than one")
    func writesLessThanOneSol() throws {
        #expect(try ShortAmountText(Amount(cents: 99)).text == "<1")
    }

    @Test(
        "under a thousand it is whole soles, with halves up",
        arguments: [(100, "1"), (27_049, "270"), (27_050, "271"), (99_949, "999")])
    func writesWholeSoles(cents: Int64, expected: String) throws {
        #expect(try ShortAmountText(Amount(cents: cents)).text == expected)
    }

    @Test(
        "thousands have one decimal under ten, and never a zero one",
        arguments: [(99_950, "1k"), (123_456, "1.2k"), (125_000, "1.3k"), (994_999, "9.9k")])
    func writesThousandsUnderTen(cents: Int64, expected: String) throws {
        #expect(try ShortAmountText(Amount(cents: cents)).text == expected)
    }

    @Test(
        "thousands from ten on have no decimal",
        arguments: [(995_000, "10k"), (1_249_900, "12k"), (99_949_999, "999k")])
    func writesThousandsFromTen(cents: Int64, expected: String) throws {
        #expect(try ShortAmountText(Amount(cents: cents)).text == expected)
    }

    @Test(
        "millions follow the same rule as thousands",
        arguments: [(99_950_000, "1M"), (123_456_789, "1.2M"), (1_249_000_000, "12M")])
    func writesMillions(cents: Int64, expected: String) throws {
        #expect(try ShortAmountText(Amount(cents: cents)).text == expected)
    }
}
