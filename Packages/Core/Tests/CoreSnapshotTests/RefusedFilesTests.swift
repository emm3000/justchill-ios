import CoreDomain
import Foundation
import Testing

@testable import CoreSnapshot

/// `docs/product/copy-file.md`, "Worked examples: the whole file".
struct RefusedFilesTests {
    @Test("a file with nothing, or only spaces and line breaks, is empty", arguments: ["", " \n", "\r\n", "\u{FEFF} "])
    func empty(text: String) {
        expect(.empty, reading: Data(text.utf8))
    }

    @Test("what has neither name of a copy is not one", arguments: ["%PDF-1.7", "{\"contacts\":[]}", "[]", "{}", "7"])
    func notSnapshot(text: String) {
        expect(.notSnapshot, reading: Data(text.utf8))
    }

    @Test("a photo is not a copy")
    func photo() {
        expect(.notSnapshot, reading: Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46]))
    }

    @Test("a copy saved again in UTF-16 is not a copy")
    func otherEncoding() throws {
        // With no letter outside ASCII, its bytes are also valid UTF-8.
        let text = "{\"schemaVersion\":7,\"exportedAt\":0}"

        expect(.notSnapshot, reading: try #require(text.data(using: .utf16LittleEndian)))
    }

    @Test("a copy cut half way is damaged")
    func cutHalfWay() throws {
        let bytes = try ExampleFile.bytes()

        expect(.damaged, reading: bytes.prefix(bytes.count / 2))
        expect(.damaged, reading: bytes.dropLast())
    }

    @Test("a copy with a byte that is not UTF-8 is damaged, also under a name nobody reads")
    func brokenByte() throws {
        let start = Data("{\"theme\":\"".utf8) + Data([0xFF]) + Data("\",".utf8)

        expect(.damaged, reading: start + (try ExampleFile.bytes().dropFirst()))
    }

    @Test("a copy inside a list is damaged")
    func insideList() throws {
        expect(.damaged, reading: Data("[".utf8) + (try ExampleFile.bytes()) + Data("]".utf8))
    }

    @Test(
        "a copy with a top-level name missing or of another type is damaged",
        arguments: [
            ("loans", nil), ("loans", "null"), ("loans", "7"),
            ("accounts", nil), ("categories", nil), ("transactions", nil), ("loanPayments", nil),
            ("monthlyLimits", nil),
            ("exportedAt", nil), ("exportedAt", "null"), ("appVersion", nil), ("appVersion", "1"),
            ("schemaVersion", "\"seis\""), ("schemaVersion", "0"), ("schemaVersion", "-1"), ("schemaVersion", "6.5"),
            ("schemaVersion", "null"),
        ] as [(String, String?)])
    func topLevel(name: String, json: String?) throws {
        var file = try ExampleFile()
        try file.set(name, to: json)

        expect(.damaged, reading: try file.bytes)
    }

    @Test(
        "a copy with a row of the wrong shape is damaged",
        arguments: [
            WrongRow("transactions", "mov-3", "categoryId", nil),
            WrongRow("transactions", "mov-3", "accountId", nil),
            WrongRow("transactions", "mov-3", "description", "null"),
            WrongRow("transactions", "mov-3", "amountCents", "\"1850\""),
            WrongRow("transactions", "mov-3", "amountCents", "18.5"),
            WrongRow("transactions", "mov-3", "amountCents", "10000000000000000000"),
            WrongRow("accounts", "acc-yape", "currency", "7"),
            WrongRow("accounts", "acc-yape", "currency", "null"),
            WrongRow("categories", "cat-mascotas", "icon", nil),
            WrongRow("loans", "loan-rosa", "interestBps", "3000000000"),
            WrongRow("loans", "loan-rosa", "direction", "\"lent\""),
            WrongRow("loans", "loan-rosa", "direction", "\"Gifted\""),
            WrongRow("loans", "loan-rosa", "direction", "null"),
            WrongRow("loanPayments", "pay-1", "note", nil),
            WrongRow("monthlyLimits", "2026-11", "amountCents", nil),
        ])
    func row(_ wrong: WrongRow) throws {
        var file = try ExampleFile()
        try file.set(wrong.name, of: wrong.id, in: wrong.list, to: wrong.json)

        expect(.damaged, reading: try file.bytes)
    }

    @Test("a version above 6 is from a newer app, whatever else it holds")
    func newerApp() {
        expect(.fromNewerApp, reading: Data("{\"schemaVersion\":7,\"ledger\":{}}".utf8))
    }

    @Test("a version from 1 to 5, or none, is from an older app", arguments: ["1", "5", nil])
    func olderApp(json: String?) throws {
        var file = try ExampleFile()
        try file.set("schemaVersion", to: json)

        expect(.fromOlderApp, reading: try file.bytes)
    }

    @Test("an older file is not called damaged for its other shape")
    func olderShape() {
        expect(.fromOlderApp, reading: Data("{\"exportedAt\":null,\"movements\":7}".utf8))
    }

    struct WrongRow: Sendable {
        let list: String
        let id: String
        let name: String
        let json: String?

        init(_ list: String, _ id: String, _ name: String, _ json: String?) {
            self.list = list
            self.id = id
            self.name = name
            self.json = json
        }
    }

    private func expect(
        _ refusal: SnapshotRefusal, reading bytes: Data, sourceLocation: SourceLocation = #_sourceLocation
    ) {
        #expect(throws: DomainError.snapshotRefused(refusal), sourceLocation: sourceLocation) {
            try SnapshotFile.read(bytes)
        }
    }
}
