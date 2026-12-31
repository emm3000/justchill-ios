import CoreDomain
import Testing

@testable import FeatureTransaction

struct EmptyMonthTextTests {
    private let november: Month

    init() throws {
        november = try Month(year: 2026, month: 11)
    }

    @Test("with nothing in the current Month there is still time")
    func describesEmptyCurrentMonth() {
        let text = EmptyMonthText(november, isClosed: false)

        #expect(text.title == "Aún no hay nada en noviembre")
        #expect(text.detail == "Lo que anotes este mes aparecerá aquí, día por día.")
    }

    @Test("with nothing in a closed Month another one is suggested")
    func describesEmptyClosedMonth() {
        let text = EmptyMonthText(november, isClosed: true)

        #expect(text.title == "No anotaste nada en noviembre")
        #expect(text.detail == "Elige otro mes para ver tus gastos día por día.")
    }
}
