import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreSnapshot

/// Files where every row lands. `docs/product/copy-file.md`, "The example file" and "Worked examples: one row changed".
struct ReadingTests {
    private var file: ExampleFile
    private var expected: EditableLedger

    init() throws {
        file = try ExampleFile()
        expected = try EditableLedger.example()
    }

    /// The database keeps a text only up to its first NUL.
    @Test("a NUL in a name, a note, an icon or a colour is dropped, and the rest is kept")
    mutating func dropsNUL() throws {
        let names = [
            ("accounts", "acc-yape", ["name": "Yape"]),
            ("categories", "cat-mascotas", ["name": "Mascotas", "icon": "gift", "color": "teal"]),
            ("transactions", "mov-3", ["description": "Menú con Ana"]),
            ("loans", "loan-rosa", ["personName": "Rosa", "personKey": "rosa", "note": "Pasaje"]),
            ("loanPayments", "pay-2", ["note": "Primera parte"]),
        ]
        for (list, id, texts) in names {
            for (name, text) in texts {
                try file.set(name, of: id, in: list, to: "\"\(text.prefix(2))\\u0000\(text.dropFirst(2))\\u0000\"")
            }
        }

        let reading = try SnapshotFile.read(file.bytes)

        #expect(reading.leftOutCount == 0)
        #expect(reading.snapshot.ledger == expected.ledger)
    }

    @Test("the example file lands whole, with the instant it was made")
    func example() throws {
        let reading = try SnapshotFile.read(try ExampleFile.bytes())

        #expect(reading.snapshot.ledger == expected.ledger)
        #expect(reading.leftOutCount == 0)
        #expect(reading.snapshot.exportedAt == (try Date("2026-12-16T02:40:00Z", strategy: .iso8601)))
        #expect(reading.snapshot.appVersion == "1.0.0")
    }

    @Test("Accounts and Categories keep the order of the file")
    func keepsOrder() throws {
        let ledger = try SnapshotFile.read(try ExampleFile.bytes()).snapshot.ledger

        #expect(ledger.accounts.map(\.name) == ["Efectivo", "Yape"])
        #expect(ledger.categories.map(\.name) == ["Comida", "Sueldo", "Mascotas"])
    }

    @Test("the example leaves the figures of the document")
    func exampleFigures() throws {
        let ledger = try SnapshotFile.read(try ExampleFile.bytes()).snapshot.ledger
        let november = try Month(year: 2026, month: 11)
        let december = try Month(year: 2026, month: 12)
        func total(_ type: MovementType, in month: Month) -> Int64 {
            ledger.movements.filter { $0.type == type && $0.occurredAt.month == month }.map(\.amount.cents).reduce(0, +)
        }
        func remaining(_ id: String) -> Int64? {
            ledger.loans.first { $0.id.rawValue == id }.map { loan in
                loan.totalDue.cents - ledger.payments.filter { $0.loanID == loan.id }.map(\.amount.cents).reduce(0, +)
            }
        }

        #expect(total(.spend, in: november) == 125_050)
        #expect(total(.spend, in: december) == 7_140)
        #expect(total(.income, in: december) == 320_000)
        #expect(ledger.monthlyLimits.limit(for: november) == nil)
        #expect(ledger.monthlyLimits.limit(for: december) == (try Amount(cents: 200_000)))
        #expect(remaining("loan-rosa") == 20_000)
        #expect(remaining("loan-beto") == 33_000)
    }

    @Test("an Amount at the top lands to the cent")
    mutating func largestAmount() throws {
        try file.set("amountCents", of: "mov-3", in: "transactions", to: "1000000000000")
        try expected.changeMovement("mov-3", cents: 1_000_000_000_000)

        try expectNothingLeftOut()
    }

    @Test(
        "a time with no seconds is at zero seconds, and a fraction of one is dropped",
        arguments: [
            ("2026-12-14T13:05", "2026-12-14 13:05:00"),
            ("2026-12-14T13:05:20.900", "2026-12-14 13:05:20"),
        ])
    mutating func loosestTimes(written: String, read: String) throws {
        try file.set("occurredAt", of: "mov-3", in: "transactions", to: "\"\(written)\"")
        try expected.changeMovement("mov-3", on: read)

        try expectNothingLeftOut()
    }

    @Test("a Movement whose Category is of the other type lands Uncategorized")
    mutating func categoryOfTheOtherType() throws {
        try file.set(
            "categoryId", of: "mov-3", in: "transactions", to: "\"e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501\"")
        try expected.changeMovement("mov-3", isUncategorized: true)

        try expectNothingLeftOut()
    }

    @Test("Movements whose Category is not in the file land Uncategorized")
    mutating func missingCategory() throws {
        try file.remove("9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02", from: "categories")
        expected.categories.removeFirst()
        try expected.changeMovement("mov-1", isUncategorized: true)
        try expected.changeMovement("mov-3", isUncategorized: true)

        try expectNothingLeftOut()
    }

    @Test("an Account of an unknown type is a Bank")
    mutating func unknownAccountType() throws {
        try file.set("type", of: "acc-yape", in: "accounts", to: "\"Crypto\"")
        expected.accounts[1] = Account(id: AccountID("acc-yape"), name: "Yape", type: .bank)

        try expectNothingLeftOut()
    }

    @Test("the currency can be missing or be another", arguments: [nil, "\"USD\""])
    mutating func anyCurrency(json: String?) throws {
        try file.set("currency", of: "acc-yape", in: "accounts", to: json)

        try expectNothingLeftOut()
    }

    @Test("the recurring rows are not looked at", arguments: [nil, "null", "7", "[{\"name\":\"Netflix\"}]"])
    mutating func recurringMovements(json: String?) throws {
        try file.set("recurringMovements", to: json)

        try expectNothingLeftOut()
    }

    @Test("a name the app does not know is ignored, at any level")
    mutating func unknownNames() throws {
        try file.set("theme", to: "{\"dark\":true}")
        try file.set("mood", of: "mov-3", in: "transactions", to: "[1]")

        try expectNothingLeftOut()
    }

    @Test("a byte order mark at the start is ignored")
    func byteOrderMark() throws {
        let reading = try SnapshotFile.read(Data([0xEF, 0xBB, 0xBF]) + (try ExampleFile.bytes()))

        #expect(reading.snapshot.ledger == expected.ledger)
    }

    @Test("a file with every list empty is an empty ledger")
    func emptyLedger() throws {
        let bytes = Data(
            """
            {"schemaVersion":6,"exportedAt":0,"appVersion":"","accounts":[],"categories":[],"transactions":[],\
            "recurringMovements":[],"loans":[],"loanPayments":[],"monthlyLimits":[]}
            """.utf8)

        let reading = try SnapshotFile.read(bytes)

        #expect(
            reading.snapshot.ledger
                == Ledger(accounts: [], categories: [], movements: [], loans: [], payments: [], monthlyLimits: []))
        #expect(reading.leftOutCount == 0)
    }

    @Test("names and notes are kept letter by letter, spaces and length included")
    mutating func textsAsWritten() throws {
        let note = "  " + String(repeating: "ñ", count: 130) + "\u{0301} "
        try file.set("personName", of: "loan-rosa", in: "loans", to: "\" Rosa  \"")
        try file.set("personKey", of: "loan-rosa", in: "loans", to: "\"ROSA\"")
        try file.set("note", of: "loan-rosa", in: "loans", to: "\"\(note)\"")

        let loan = try #require(try SnapshotFile.read(file.bytes).snapshot.ledger.loans.last)

        #expect(loan.person.name == " Rosa  ")
        #expect(loan.person.key.rawValue == "ROSA")
        #expect(Array(loan.note.unicodeScalars) == Array(note.unicodeScalars))
    }

    @Test("odd figures that mean something land as written")
    mutating func uncheckedFigures() throws {
        try file.set("interestBps", of: "loan-rosa", in: "loans", to: "-20000")
        try file.set("totalDueCents", of: "loan-rosa", in: "loans", to: "1")
        try file.set("amountCents", of: "2026-12", in: "monthlyLimits", to: "0")

        let reading = try SnapshotFile.read(file.bytes)

        #expect(reading.leftOutCount == 0)
        #expect(reading.snapshot.ledger.loans.last?.interest.basisPoints == -20_000)
        #expect(reading.snapshot.ledger.loans.last?.totalDue.cents == 1)
        #expect(reading.snapshot.ledger.monthlyLimits.last?.amount == .zero)
    }

    private func expectNothingLeftOut(sourceLocation: SourceLocation = #_sourceLocation) throws {
        let reading = try SnapshotFile.read(file.bytes)

        #expect(reading.snapshot.ledger == expected.ledger, sourceLocation: sourceLocation)
        #expect(reading.leftOutCount == 0, sourceLocation: sourceLocation)
    }
}
