import CoreDomain
import Testing

struct TypedAmountTests {
    struct Typing: Sendable {
        let keys: String
        let shown: String
        let cents: Int64
    }

    private static let typings = [
        Typing(keys: "18", shown: "18", cents: 1_800),
        Typing(keys: ".", shown: "0.", cents: 0),
        Typing(keys: "05", shown: "5", cents: 500),
        Typing(keys: "1250.5", shown: "1,250.5", cents: 125_050),
        Typing(keys: "18.05", shown: "18.05", cents: 1_805),
        Typing(keys: "18.⌫", shown: "18", cents: 1_800),
        Typing(keys: "9999999.99", shown: "9,999,999.99", cents: 999_999_999),
    ]

    @Test("typed keys are shown with the thousands grouped", arguments: typings)
    func shows(typing: Typing) throws {
        #expect(try typedAmount(typing.keys).shown == typing.shown)
    }

    @Test(
        "a stored Amount opens as it would be typed",
        arguments: [
            (1_800, "18"), (1_850, "18.50"), (1_805, "18.05"), (50, "0.50"), (320_050, "3,200.50"),
            (999_999_999, "9,999,999.99"),
        ])
    func opensStored(cents: Int64, shown: String) throws {
        #expect(TypedAmount(try Amount(cents: cents)).shown == shown)
    }

    @Test("typed keys count as cents", arguments: typings)
    func counts(typing: Typing) throws {
        #expect(try typedAmount(typing.keys).amount.cents == typing.cents)
    }

    @Test(
        "a key that does not fit changes nothing",
        arguments: [("0", "0"), ("18.5", "."), ("18.50", "9"), ("1234567", "8"), ("", "⌫")])
    func refusesKey(typedSoFar: String, key: String) throws {
        let before = try typedAmount(typedSoFar)

        #expect(try typedAmount(typedSoFar + key) == before)
    }

    @Test("an opened Amount of 8 digits or more takes no more soles", arguments: [1_234_567_800, 100_000_000_000])
    func refusesDigitOnLongAmount(cents: Int64) throws {
        var typed = TypedAmount(try Amount(cents: cents))
        let before = typed

        typed.enter(try #require(Digit(rawValue: 9)))

        #expect(typed == before)
    }

    @Test("no key takes an opened Amount above the top")
    func staysWithinTheTop() throws {
        var typed = TypedAmount(try Amount(cents: 1_000_000_000_000))

        typed.enterDecimalPoint()
        typed.enter(try #require(Digit(rawValue: 9)))

        #expect(typed.amount.cents == 1_000_000_000_000)
    }

    @Test("holding delete clears everything")
    func clears() throws {
        var typed = try typedAmount("1250.5")

        typed.clear()

        #expect(typed == TypedAmount())
    }

    private func typedAmount(_ keys: String) throws -> TypedAmount {
        var typed = TypedAmount()
        for key in keys {
            switch key {
            case ".": typed.enterDecimalPoint()
            case "⌫": typed.deleteLast()
            default: typed.enter(try #require(key.wholeNumberValue.flatMap(Digit.init)))
            }
        }
        return typed
    }
}
