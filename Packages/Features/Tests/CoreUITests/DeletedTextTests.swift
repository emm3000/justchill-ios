import CoreDomain
import CoreUI
import Foundation
import Testing

struct DeletedTextTests {
    private let food = Category(
        id: CategoryID("food"), name: "Comida", iconID: "food", colorID: "orange", type: .spend,
        createdAt: Date(timeIntervalSince1970: 0))

    @Test("a delete names the note of the Movement")
    func namesNote() throws {
        #expect(try deletedText(note: " Almuerzo ", in: food) == "Borraste Almuerzo, S/\u{00A0}18.00")
    }

    @Test("with no note, or only spaces, it names the Category", arguments: ["", "  "])
    func namesCategory(note: String) throws {
        #expect(try deletedText(note: note, in: food) == "Borraste Comida, S/\u{00A0}18.00")
    }

    @Test(
        "with neither, it names the type",
        arguments: [
            (MovementType.spend, "Borraste un gasto de S/\u{00A0}18.00"),
            (.income, "Borraste un ingreso de S/\u{00A0}18.00"),
        ])
    func namesType(type: MovementType, expected: String) throws {
        #expect(try deletedText(type, note: "", in: nil) == expected)
    }

    private func deletedText(
        _ type: MovementType = .spend, note: String, in category: CoreDomain.Category?
    ) throws -> String {
        let movement = Movement(
            id: MovementID("lunch"),
            type: type,
            amount: try Amount(cents: 1_800),
            description: note,
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 27, hour: 13, minute: 45, second: 10),
            accountID: AccountID("cash"),
            categoryID: category?.id
        )
        return DeletedText(movement, in: category).text
    }
}
