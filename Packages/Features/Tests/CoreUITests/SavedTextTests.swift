import CoreDomain
import CoreUI
import Foundation
import Testing

struct SavedTextTests {
    @Test("a save says its Amount and its Category")
    func saysAmountAndCategory() throws {
        let food = Category(
            id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend,
            createdAt: Date(timeIntervalSince1970: 0))
        let lunch = Movement(
            id: MovementID("lunch"),
            type: .spend,
            amount: try Amount(cents: 1_800),
            description: "",
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 15, hour: 12, minute: 0, second: 0),
            accountID: AccountID("cash"),
            categoryID: food.id
        )

        #expect(SavedText(lunch, in: food).text == "Guardaste S/\u{00A0}18.00 en Comida")
    }

    @Test("a save with no Category says so")
    func saysNoCategory() throws {
        let lunch = Movement(
            id: MovementID("lunch"),
            type: .spend,
            amount: try Amount(cents: 1_800),
            description: "",
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 15, hour: 12, minute: 0, second: 0),
            accountID: AccountID("cash"),
            categoryID: nil
        )

        #expect(SavedText(lunch, in: nil).text == "Guardaste S/\u{00A0}18.00 sin categoría")
    }
}
