import CoreDomain
import Testing

struct TypedAmountTests {
    struct Typing: Sendable {
        let keys: String
        let shown: String
        let cents: Int64
    }

    @Test(
        "the keys typed are shown grouped and count as cents",
        arguments: [
            Typing(keys: "18", shown: "18", cents: 1_800),
            Typing(keys: ".", shown: "0.", cents: 0),
            Typing(keys: "05", shown: "5", cents: 500),
            Typing(keys: "1250.5", shown: "1,250.5", cents: 125_050),
            Typing(keys: "18.05", shown: "18.05", cents: 1_805),
            Typing(keys: "18.⌫", shown: "18", cents: 1_800),
            Typing(keys: "9999999.99", shown: "9,999,999.99", cents: 999_999_999),
        ])
    func showsAndCounts(typing: Typing) {
        let typed = typedAmount(typing.keys)

        #expect(typed.shown == typing.shown)
        #expect(typed.amount.cents == typing.cents)
    }

    @Test(
        "a key that does not fit changes nothing",
        arguments: [("0", "0"), ("18.5", "."), ("18.50", "9"), ("1234567", "8"), ("", "⌫")])
    func refusesKey(typedSoFar: String, key: String) {
        let before = typedAmount(typedSoFar)

        #expect(typedAmount(typedSoFar + key) == before)
    }

    @Test("holding delete clears everything")
    func clears() {
        var typed = typedAmount("1250.5")

        typed.clear()

        #expect(typed == TypedAmount())
    }

    private func typedAmount(_ keys: String) -> TypedAmount {
        var typed = TypedAmount()
        for key in keys {
            switch key {
            case ".": typed.enterDecimalPoint()
            case "⌫": typed.deleteLast()
            default: typed.enter(digit: key.wholeNumberValue ?? 0)
            }
        }
        return typed
    }
}
