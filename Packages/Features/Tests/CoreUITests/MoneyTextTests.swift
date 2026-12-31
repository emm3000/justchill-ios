import CoreDomain
import CoreUI
import Testing

struct MoneyTextTests {
    @Test("writes soles with comma thousands, dot decimals and a space that does not break after S/")
    func writesUnsignedAmount() throws {
        let lunch: Amount = try Amount(cents: 123_456)

        #expect(MoneyText(lunch).text == "S/\u{00A0}1,234.56")
    }

    @Test("puts the plus before the symbol for a positive amount")
    func writesPositiveAmount() throws {
        let salary: Amount = try Amount(cents: 123_456)

        #expect(MoneyText(salary, sign: .positive).text == "+S/\u{00A0}1,234.56")
    }

    @Test("puts the Unicode minus, never the hyphen, before the symbol for a negative amount")
    func writesNegativeAmount() throws {
        let shortfall: Amount = try Amount(cents: 123_456)
        let text: String = MoneyText(shortfall, sign: .negative).text

        #expect(text == "\u{2212}S/\u{00A0}1,234.56")
        #expect(!text.contains("-"))
    }

    @Test(
        "always writes two decimals",
        arguments: [
            (Int64(0), "S/\u{00A0}0.00"),
            (Int64(5), "S/\u{00A0}0.05"),
            (Int64(100), "S/\u{00A0}1.00"),
            (Int64(1_050), "S/\u{00A0}10.50"),
        ])
    func writesTwoDecimals(cents: Int64, expected: String) throws {
        let amount: Amount = try Amount(cents: cents)

        #expect(MoneyText(amount).text == expected)
    }

    @Test(
        "groups every three integer digits",
        arguments: [
            (Int64(99_999), "S/\u{00A0}999.99"),
            (Int64(100_000), "S/\u{00A0}1,000.00"),
            (Int64(123_456_789), "S/\u{00A0}1,234,567.89"),
            (Int64(100_000_000_000), "S/\u{00A0}1,000,000,000.00"),
        ])
    func groupsThousands(cents: Int64, expected: String) throws {
        let amount: Amount = try Amount(cents: cents)

        #expect(MoneyText(amount).text == expected)
    }

    @Test(
        "pairs the sign with a word VoiceOver reads",
        arguments: [
            (MoneySign.unsigned, "1,234.56 soles"),
            (MoneySign.positive, "más 1,234.56 soles"),
            (MoneySign.negative, "menos 1,234.56 soles"),
        ])
    func speaksSign(sign: MoneySign, expected: String) throws {
        let amount: Amount = try Amount(cents: 123_456)

        #expect(MoneyText(amount, sign: sign).spokenText == expected)
    }

    @Test("a Net above zero has a plus")
    func signsPositiveNet() throws {
        #expect(MoneyText(.positive(try Amount(cents: 204_250))).text == "+S/\u{00A0}2,042.50")
    }

    @Test("a Net of zero has no sign")
    func leavesZeroNetUnsigned() {
        #expect(MoneyText(Net.zero).text == "S/\u{00A0}0.00")
    }

    @Test("a Net below zero has a minus")
    func signsNegativeNet() throws {
        #expect(MoneyText(.negative(try Amount(cents: 95_000))).text == "\u{2212}S/\u{00A0}950.00")
    }
}
