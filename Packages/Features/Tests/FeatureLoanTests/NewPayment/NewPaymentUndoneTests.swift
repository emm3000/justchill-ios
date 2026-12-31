import CoreDomain
import CoreTesting
import Testing

@testable import CoreUI
@testable import FeatureLoan

/// "Deshacer" after a Payment was saved, and the pad that it brings back. `docs/product/debts.md`, "Deshacer".
@Suite(.timeLimit(.minutes(1)))
struct NewPaymentUndoneTests {
    private let fixture: LoanFixture
    /// 28 Dec 2026, 13:45 in Lima.
    private let clock: MovableClock
    private let loans: InMemoryLoanRepository
    private let undoing = UndoingFixture()

    init() throws {
        fixture = try LoanFixture()
        clock = try MovableClock("2026-12-28T18:45:00Z")
        loans = fixture.makeRepository(try AnaLoans.both(), clock: clock)
    }

    @Test("every Payment of the save is deleted, and the pad has the whole Amount, the method, the day and the note")
    func bringsPadBack() async throws {
        let saved = try await saveOnBothLoans()
        #expect(saved.count == 2)

        let undone = try #require(await undo(saved))

        #expect(try loans.stored.loans == AnaLoans.both())
        let model = fixture.makeNewPaymentModel(undone: undone, loans: loans, clock: clock)
        #expect(model.typedAmount.shown == "200")
        #expect(model.method == .transfer)
        #expect(try model.day == .fixture("2026-12-27"))
        #expect(model.noteText == "Yape")
        #expect(model.answer == .notSavedAnymore)
    }

    @Test("it saves again with new ids and the hour of the first, also with another day picked")
    func savesAgain() async throws {
        let saved = try await saveOnBothLoans()
        let undone = try #require(await undo(saved))
        try clock.move(to: "2026-12-28T18:47:00Z")
        let model = fixture.makeNewPaymentModel(undone: undone, loans: loans, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        model.pickDay(try .fixture("2026-12-20"))

        let again = try #require(await model.save())

        #expect(try again.map(\.paidAt) == Array(repeating: .fixture("2026-12-20 13:45:00"), count: 2))
        #expect(Set(again.map(\.id)).isDisjoint(with: saved.map(\.id)))
    }

    @Test("when one of its Payments changed since, none is undone and no pad comes back")
    func refusesChangedPayment() async throws {
        let saved = try await saveOnBothLoans()
        let last = try #require(saved.last)
        try await loans.edit(last, with: PaymentChanges(method: .cash))
        let changed = loans.stored

        #expect(await undo(saved) == nil)

        #expect(loans.stored == changed)
        #expect(undoing.messages.offer?.shownText == "No se pudo deshacer. Prueba otra vez")
    }

    @Test("a failure wins over \"Ya no está guardado\", which is back when the Amount changes")
    func saysFailureFirst() async throws {
        let undone = try #require(await undo(try await saveOnBothLoans()))
        let failing = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let model = fixture.makeNewPaymentModel(undone: undone, loans: failing)
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.save()
        #expect(model.answer == .saveFailed)
        model.press(.delete)

        #expect(model.answer == .notSavedAnymore)
    }

    /// S/ 200.00 that Ana gave on 27 December, noted at 13:45.
    private func saveOnBothLoans() async throws -> [Payment] {
        let model = fixture.makeNewPaymentModel(loans: loans, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type("200")
        model.pick(.transfer)
        model.pickDay(try .fixture("2026-12-27"))
        model.changeNote(to: "Yape")
        return try #require(await model.save())
    }

    /// What the pad that comes back is given. Nil when it was refused.
    private func undo(_ saved: [Payment]) async -> [Payment]? {
        await undoing.undo(saved, saying: SavedLoanText(saved, with: fixture.ana, .lent).text) {
            [loans] () async throws(DomainError) in
            try await loans.undoAdding(saved)
        }
    }
}
