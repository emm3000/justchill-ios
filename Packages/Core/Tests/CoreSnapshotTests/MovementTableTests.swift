import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreSnapshot

/// `docs/product/copies.md`, "The table for a spreadsheet".
struct MovementTableTests {
    private let header = "\u{FEFF}fecha,tipo,monto,cuenta,categoría,nota\r\n"

    @Test("an empty ledger is the first line alone, after its byte order mark")
    func emptyLedger() async {
        let written = await MovementTable.bytes(of: [])

        #expect(Array(written.prefix(3)) == [0xEF, 0xBB, 0xBF])
        #expect(written == Data(header.utf8))
    }

    @Test("the example ledger gives the table of the document, byte by byte")
    func writesExample() async throws {
        let repository = InMemorySnapshotRepository(ledger: try EditableLedger.example().ledger)

        let written = await MovementTable.bytes(of: try await repository.listedMovements())

        let expected =
            header
            + "2026-11-27,Gasto,1250.50,Efectivo,Comida,Cena de la oficina\r\n"
            + "2026-12-01,Ingreso,3200.00,Yape,Sueldo,\r\n"
            + "2026-12-14,Gasto,18.50,Efectivo,Comida,Menú con Ana\r\n"
            + "2026-12-14,Gasto,45.90,Yape,Mascotas,\r\n"
            + "2026-12-15,Gasto,7.00,Efectivo,,\"Taxi, \"\"ida\"\"\"\r\n"
        #expect(String(decoding: written, as: UTF8.self) == expected)
        #expect(written == Data(expected.utf8))
    }

    @Test(
        "a field with a comma, a quote, a CR or an LF goes between quotes, with each quote doubled",
        arguments: [
            ("a,b", "\"a,b\""),
            ("a\"b", "\"a\"\"b\""),
            ("a\rb", "\"a\rb\""),
            ("a\nb", "\"a\nb\""),
            ("a\r\nb", "\"a\r\nb\""),
            // A combining mark after a quote or a comma makes one character of the two.
            ("\"\u{0301},\u{0301}", "\"\"\"\u{0301},\u{0301}\""),
            ("a;b\t'c' d", "a;b\t'c' d"),
        ])
    func quotes(text: String, field: String) async throws {
        let movement = try listed("m", note: text, account: text, category: text)

        let written = await MovementTable.bytes(of: [movement])

        #expect(written == Data((header + "2026-12-14,Gasto,1.00,\(field),\(field),\(field)\r\n").utf8))
    }

    @Test(
        "an Amount is written from its whole cents",
        arguments: [
            (0, "0.00"), (5, "0.05"), (125_050, "1250.50"),
            (Amount.largestStored.cents, "10000000000.00"),
            // No floating point value holds these cents.
            (Int64.max, "92233720368547758.07"),
        ] as [(Int64, String)])
    func writesAmounts(cents: Int64, text: String) async throws {
        let movement = try listed("m", cents: cents)

        let written = await MovementTable.bytes(of: [movement])

        #expect(written == Data((header + "2026-12-14,Gasto,\(text),Efectivo,,\r\n").utf8))
    }

    @Test("oldest first by date and time; on a tie, by id")
    func orders() async throws {
        let movements = [
            try listed("b", note: "tie b", on: "2026-12-14 08:00:00"),
            try listed("c", note: "later that day", on: "2026-12-14 08:00:01"),
            try listed("a", note: "tie a", on: "2026-12-14 08:00:00"),
            try listed("z", note: "oldest", on: "2025-12-31 23:59:59"),
        ]

        let written = await MovementTable.bytes(of: movements)

        let notes = String(decoding: written, as: UTF8.self).split(separator: "\r\n").dropFirst()
            .map { String($0.split(separator: ",").last ?? "") }
        #expect(notes == ["oldest", "tie a", "tie b", "later that day"])
    }

    @Test("the names offered carry the day")
    func fileNames() throws {
        let day = try Day(year: 2026, month: 3, day: 5)

        #expect(MovementTable.fileName(on: day) == "justchill-movimientos-2026-03-05.csv")
        #expect(SnapshotFile.fileName(on: day) == "justchill-backup-2026-03-05.json")
    }

    private func listed(
        _ id: String, cents: Int64 = 100, note: String = "", on occurredAt: String = "2026-12-14 12:00:00",
        account: String = "Efectivo", category: String? = nil
    ) throws -> ListedMovement {
        let account = Account(id: AccountID("acc"), name: account, type: .cash)
        let category = category.map {
            CoreDomain.Category(
                id: CategoryID("cat"), name: $0, iconID: "gift", colorID: "teal", type: .spend,
                createdAt: .distantPast)
        }
        let movement = Movement(
            id: MovementID(id), type: .spend, amount: try Amount(cents: cents), description: note,
            occurredAt: try .fixture(occurredAt), accountID: account.id, categoryID: category?.id)
        return ListedMovement(movement: movement, category: category, account: account)
    }
}
