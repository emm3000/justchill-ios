import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// The values of the page of a debt. `docs/product/debts.md`, "The pages that edit".
@Suite(.timeLimit(.minutes(1)))
struct EditLoanChangeTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it shows the Principal and not the Total due, with every other value as it is stored")
    func showsStored() async throws {
        let withInterest = try LoanWithPayments.fixture(
            "a", cents: 20_000, interest: Interest(stored: 750), totalDue: 21_500, note: " Pasajes ", on: "2026-11-22")
        let (model, observing) = await openModel([withInterest], "a")
        defer { observing.cancel() }
        let edited = try #require(model.edited)

        #expect(edited.principal.cents == 20_000)
        #expect(edited.person.name == "Ana Torres")
        #expect(edited.day == (try .fixture("2026-11-22")))
        #expect(edited.noteOrNone == "Pasajes")
        #expect(edited.interest.textOrNone == "7.5%")
        #expect(!model.hasChanges)
        #expect(!model.canSave)
        #expect(model.answer == nil)
    }

    @Test("with no note and no Interest, each row says so")
    func saysNone() async throws {
        let (model, observing) = await openModel([try .fixture("a", cents: 100, on: "2026-11-22")], "a")
        defer { observing.cancel() }

        #expect(model.edited?.noteOrNone == "Sin nota")
        #expect(model.edited?.interest.textOrNone == "Sin interés")
    }

    @Test(
        "each value that is changed is a change, and putting it back by hand is none",
        arguments: EditedValue.allCases)
    func comparesWithStored(value: EditedValue) async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }

        try value.change(model)
        #expect(model.hasChanges)
        #expect(model.canSave)
        try value.putBack(model)

        #expect(!model.hasChanges)
        #expect(!model.canSave)
    }

    @Test("a zero Amount keeps the one there was")
    func ignoresZero() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }
        model.changePrincipal(to: try Amount(cents: 20_000))

        model.changePrincipal(to: .zero)

        #expect(model.edited?.principal.cents == 20_000)
    }

    @Test("\"Dejar como estaba\" puts every value back")
    func forgetsChanges() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }
        for value in EditedValue.allCases { try value.change(model) }
        model.closeNote()
        model.closeInterest()

        model.forgetChanges()

        #expect(!model.hasChanges)
        #expect(model.edited?.principal.cents == 18_000)
        #expect(model.edited?.person == fixture.ana)
        #expect(model.noteText == "Entradas al concierto")
    }

    @Test("a note loses the spaces at its ends when it is closed")
    func trimsNote() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }

        model.changeNote(to: " Pasajes ")
        #expect(model.noteText == " Pasajes ")
        model.closeNote()

        #expect(model.noteText == "Pasajes")
    }

    @Test("a note of 130 characters, from a copy, can lose one and cannot gain one")
    func shortensLongNote() async throws {
        let long = try LoanWithPayments.fixture(
            "a", cents: 100, note: String(repeating: "a", count: 130), on: "2026-11-22")
        let loans = fixture.makeRepository([long])
        let model = fixture.makeEditLoanModel("a", loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeNote(to: String(repeating: "a", count: 131))
        #expect(model.isNoteRefused)
        #expect(!model.hasChanges)
        model.changeNote(to: String(repeating: "a", count: 129))
        #expect(!model.isNoteRefused)
        _ = await model.save()

        #expect(loans.stored.loan(LoanID("a"))?.loan.note.count == 129)
    }

    @Test("an Interest above 100 is refused and the page keeps the one there was")
    func refusesHighInterest() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }
        model.changeInterest(to: "10")

        model.changeInterest(to: "101")
        #expect(model.typedInterest.isAboveHighest)
        #expect(model.edited?.interest.textOrNone == "10%")
        model.closeInterest()

        #expect(!model.typedInterest.isAboveHighest)
        #expect(model.typedInterest.text == "10")
    }

    @Test("a debt dated after today opens the date picker on today")
    func opensPickerToday() async throws {
        let (model, observing) = await openModel([try .fixture("a", cents: 100, on: "2026-12-30")], "a")
        defer { observing.cancel() }

        #expect(model.pickedDate == fixture.decemberNoon.now)
    }

    @Test("at midnight today moves, and the day of the debt does not")
    func movesToday() async throws {
        let clock = try MovableClock("2026-12-28T17:00:00Z")
        let model = fixture.makeEditLoanModel(loans: fixture.makeRepository(try AnaLoans.both()), clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }

        try clock.move(to: "2026-12-29T05:00:00Z")
        model.dayChanged()

        #expect(model.today == (try .fixture("2026-12-29")))
        #expect(!model.hasChanges)
    }

    private func openModel(
        _ stored: [LoanWithPayments], _ id: String = "concert"
    ) async -> (EditLoanModel, Task<Void, Never>) {
        let model = fixture.makeEditLoanModel(id, loans: fixture.makeRepository(stored))
        return (model, await model.open())
    }
}

/// Each value that the page of the debt of the concert can change.
enum EditedValue: CaseIterable {
    case principal, person, day, note, interest

    func change(_ model: EditLoanModel) throws {
        switch self {
        case .principal: model.changePrincipal(to: try Amount(cents: 20_000))
        case .person: _ = model.pick(typed: "Luis")
        case .day: model.pickDay(try .fixture("2026-11-23"))
        case .note: model.changeNote(to: "Pasajes")
        case .interest: model.changeInterest(to: "10")
        }
    }

    func putBack(_ model: EditLoanModel) throws {
        switch self {
        case .principal: model.changePrincipal(to: try Amount(cents: 18_000))
        case .person: model.pick(Person(name: "Ana Torres", key: PersonKey("Ana Torres")))
        case .day: model.pickDay(try .fixture("2026-11-22"))
        case .note: model.changeNote(to: "Entradas al concierto")
        case .interest: model.changeInterest(to: "")
        }
    }
}
