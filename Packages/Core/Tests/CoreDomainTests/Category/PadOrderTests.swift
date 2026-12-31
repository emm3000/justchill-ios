import CoreDomain
import CoreTesting
import Foundation
import Testing

struct PadOrderTests {
    private let december: Date
    private let february: Date

    init() throws {
        december = try FixedClock("2026-12-15T12:00:00Z").now
        february = try FixedClock("2027-02-15T12:00:00Z").now
    }

    @Test(
        "in December a use dated from 1 September to 30 November counts",
        arguments: [
            ("2026-08-31T23:59:59", false),
            ("2026-09-01T00:00:00", true),
            ("2026-11-30T23:59:59", true),
            ("2026-12-01T00:00:00", false),
        ])
    func countsThreeMonthsBeforeDecember(dated: String, counts: Bool) throws {
        let uses = [try use("Ropa", at: dated, savedAt: "2026-08-01T00:00:00")]

        #expect(try isCounted(uses, now: december) == counts)
    }

    @Test(
        "in February the Months counted are November to January",
        arguments: [
            ("2026-10-31T23:59:59", false),
            ("2026-11-01T00:00:00", true),
            ("2027-01-31T23:59:59", true),
            ("2027-02-01T00:00:00", false),
        ])
    func countsAcrossTheYear(dated: String, counts: Bool) throws {
        let uses = [try use("Ropa", at: dated, savedAt: "2026-10-01T00:00:00")]

        #expect(try isCounted(uses, now: february) == counts)
    }

    @Test(
        "a Movement dated 30 November counts in December only if it was saved before December",
        arguments: [("2026-11-30T12:00:00", true), ("2026-12-02T12:00:00", false)])
    func countsOnlyWhatWasSavedBeforeTheMonth(savedAt: String, counts: Bool) throws {
        let uses = [try use("Ropa", at: "2026-11-30T12:00:00", savedAt: savedAt)]

        #expect(try isCounted(uses, now: december) == counts)
    }

    @Test("a Movement saved this Month moves no Category, by the local midnight")
    func ignoresWhatWasSavedThisMonth() throws {
        let lima = try TimeZone.fixture("America/Lima")
        let categories = [category("Comida", createdAt: 1), category("Ropa", createdAt: 2)]
        // In UTC this save is already in December.
        let lateNovember = [
            try use("Ropa", at: "2026-11-30T23:00:00", in: lima)
        ]
        let savedInDecember = [
            try use("Ropa", at: "2026-11-30T23:00:00", savedAt: "2026-12-01T00:00:00", in: lima)
        ]

        let counted = categories.inPadOrder(of: .spend, uses: lateNovember, now: december, in: lima)
        let ignored = categories.inPadOrder(of: .spend, uses: savedInDecember, now: december, in: lima)

        #expect(counted.map(\.name) == ["Ropa", "Comida"])
        #expect(ignored.map(\.name) == ["Comida", "Ropa"])
    }

    @Test("Movements that a Restore wrote together count, also when it ran this Month")
    func countsWhatARestoreWrote() throws {
        let uses = [
            try use("Ropa", at: "2026-11-03T12:00:00", savedAt: "2026-12-10T12:00:00"),
            try use("Ropa", at: "2026-10-03T12:00:00", savedAt: "2026-12-10T12:00:00"),
            try use("Comida", at: "2026-11-20T12:00:00", savedAt: "2026-12-10T12:00:00"),
        ]
        let categories = [category("Comida", createdAt: 1), category("Ropa", createdAt: 2)]

        let ordered = categories.inPadOrder(of: .spend, uses: uses, now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["Ropa", "Comida"])
    }

    @Test("a Restore is known by an Income that it wrote with a single Spend")
    func knowsARestoreByAnIncome() throws {
        let uses = [
            try use("Ropa", at: "2026-11-03T12:00:00", savedAt: "2026-12-10T12:00:00"),
            try use("Sueldo", at: "2026-11-01T12:00:00", savedAt: "2026-12-10T12:00:00"),
        ]
        let categories = [
            category("Comida", createdAt: 1), category("Ropa", createdAt: 2), category("Sueldo", .income, createdAt: 3),
        ]

        let ordered = categories.inPadOrder(of: .spend, uses: uses, now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["Ropa", "Comida"])
    }

    @Test("a Restore is known by a Movement older than the three Months before")
    func knowsARestoreByAnOldMovement() throws {
        let uses = [
            try use("Ropa", at: "2026-11-03T12:00:00", savedAt: "2026-12-10T12:00:00"),
            try use("Comida", at: "2025-01-03T12:00:00", savedAt: "2026-12-10T12:00:00"),
        ]

        #expect(try isCounted(uses, now: december))
    }

    @Test("of what a Restore wrote, only the three Months before count")
    func countsOnlyThreeMonthsOfARestore() throws {
        let uses = [
            try use("Ropa", at: "2026-08-31T12:00:00", savedAt: "2026-12-10T12:00:00"),
            try use("Ropa", at: "2026-12-01T12:00:00", savedAt: "2026-12-10T12:00:00"),
        ]

        #expect(try !isCounted(uses, now: december))
    }

    @Test("the Category used most comes first")
    func ordersByUses() throws {
        let uses = [
            try use("Comida", at: "2026-11-03T12:00:00"),
            try use("Ropa", at: "2026-10-03T12:00:00"),
            try use("Ropa", at: "2026-10-03T13:00:00"),
        ]

        let ordered = [category("Comida", createdAt: 1), category("Ropa", createdAt: 2)]
            .inPadOrder(of: .spend, uses: uses, now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["Ropa", "Comida"])
    }

    @Test("on a tie of uses, the Category whose latest use is dated later comes first")
    func breaksTiesByLatestUse() throws {
        let uses = [
            try use("Comida", at: "2026-11-03T12:00:00"),
            try use("Comida", at: "2026-09-03T12:00:00"),
            try use("Ropa", at: "2026-10-03T12:00:00"),
            try use("Ropa", at: "2026-10-03T13:00:00"),
        ]

        let ordered = [category("Ropa", createdAt: 1), category("Comida", createdAt: 2)]
            .inPadOrder(of: .spend, uses: uses, now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["Comida", "Ropa"])
    }

    @Test("among Categories never used, the one created first comes first")
    func breaksTiesByCreation() {
        let ordered = [category("Comida", createdAt: 2), category("Ropa", createdAt: 1)]
            .inPadOrder(of: .spend, uses: [], now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["Ropa", "Comida"])
    }

    @Test("Categories created together go by name, ignoring case and accents")
    func breaksTiesByName() {
        let ordered = [category("Ropa"), category("Éxitos"), category("comida")]
            .inPadOrder(of: .spend, uses: [], now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["comida", "Éxitos", "Ropa"])
    }

    @Test("leaves out the Categories of the other type")
    func keepsOneType() {
        let ordered = [category("Sueldo", .income), category("Comida")]
            .inPadOrder(of: .income, uses: [], now: december, in: .gmt)

        #expect(ordered.map(\.name) == ["Sueldo"])
    }

    // Ropa was created after Comida, so it comes first only when its use counts.
    private func isCounted(_ uses: [CategoryUse], now: Date) throws -> Bool {
        let ordered = [category("Comida", createdAt: 1), category("Ropa", createdAt: 2)]
            .inPadOrder(of: .spend, uses: uses, now: now, in: .gmt)
        return ordered.first?.name == "Ropa"
    }
}
