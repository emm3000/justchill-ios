import CoreUI
import SwiftUI
import Testing

struct MoneySignTests {
    @Test("only money that came in wears the income colour")
    func tintsOnlyPositive() {
        #expect(MoneySign.positive.tint == AppColor.income)
        #expect(MoneySign.unsigned.tint == .primary)
        #expect(MoneySign.negative.tint == .primary)
    }
}
