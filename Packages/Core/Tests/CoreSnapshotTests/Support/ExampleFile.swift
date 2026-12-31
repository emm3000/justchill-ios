import Foundation
import Testing

struct ExampleFile {
    private static let idNames = [
        "accounts": "accountId", "categories": "categoryId", "transactions": "transactionId",
        "loans": "loanId", "loanPayments": "paymentId", "monthlyLimits": "month",
    ]

    private var names: [String: Any]

    static func bytes() throws -> Data {
        let url = try #require(
            Bundle.module.url(forResource: "example", withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    init() throws {
        names = try #require(try JSONSerialization.jsonObject(with: ExampleFile.bytes()) as? [String: Any])
    }

    var bytes: Data {
        get throws { try JSONSerialization.data(withJSONObject: names) }
    }

    mutating func set(_ name: String, to json: String?) throws {
        names[name] = try json.map(ExampleFile.value)
    }

    mutating func set(_ name: String, of id: String, in list: String, to json: String?) throws {
        var rows = try rows(of: list)
        let index = try #require(try rows.firstIndex(where: isRow(id, of: list)))
        rows[index][name] = try json.map(ExampleFile.value)
        names[list] = rows
    }

    mutating func remove(_ id: String, from list: String) throws {
        var rows = try rows(of: list)
        rows.remove(at: try #require(try rows.firstIndex(where: isRow(id, of: list))))
        names[list] = rows
    }

    mutating func repeatRow(_ id: String, in list: String, with name: String, as json: String) throws {
        var rows = try rows(of: list)
        var row = try #require(try rows.first(where: isRow(id, of: list)))
        row[name] = try ExampleFile.value(json)
        rows.append(row)
        names[list] = rows
    }

    private func rows(of list: String) throws -> [[String: Any]] {
        try #require(names[list] as? [[String: Any]])
    }

    private func isRow(_ id: String, of list: String) throws -> ([String: Any]) -> Bool {
        let idName = try #require(ExampleFile.idNames[list])
        return { $0[idName] as? String == id }
    }

    private static func value(_ json: String) throws -> Any {
        try JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed)
    }
}
