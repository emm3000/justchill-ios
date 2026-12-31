import CoreDomain
import Testing

@testable import FeatureTransaction

struct SpokenAmountTests {
    @Test("nothing typed is read as no Amount")
    func readsNothing() {
        #expect(TypedAmount().spokenText == "Sin monto")
    }

    @Test("the Amount is read as it is shown")
    func readsAmount() {
        var typed = TypedAmount()
        for digit in [Digit.one, .two, .five, .zero] { typed.enter(digit) }
        typed.enterDecimalPoint()
        typed.enter(.five)

        #expect(typed.spokenText == "S/ 1,250.5")
    }

    @Test("a point with no decimals yet is read as a word")
    func readsPoint() {
        var typed = TypedAmount()
        for digit in [Digit.one, .eight] { typed.enter(digit) }
        typed.enterDecimalPoint()

        #expect(typed.spokenText == "S/ 18, punto")
    }
}
