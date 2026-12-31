import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// The values of the page of a Payment. `docs/product/debts.md`, "The pages that edit".
@Suite(.timeLimit(.minutes(1)))
struct EditPaymentChangeTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it shows each value as it is stored, and the debt it is of")
    func showsStored() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }
        let edited = try #require(model.edited)

        #expect(edited.amount.cents == 5_500)
        #expect(edited.loan.loan.name.text(today: model.today) == "Entradas al concierto")
        #expect(edited.method.name == "Efectivo")
        #expect(edited.day == (try .fixture("2026-12-20")))
        #expect(edited.noteOrNone == "Sin nota")
        #expect(!model.canSave)
        #expect(model.answer == nil)
    }

    @Test(
        "the title has the first word of the name as it is shown now",
        arguments: [(LoanDirection.lent, "Ana te pagó"), (.borrowed, "Le pagaste a Ana")])
    func titles(direction: LoanDirection, expected: String) async throws {
        let (model, observing) = await openModel([
            try .fixture(
                "concert", direction, person: "ANA TORRES", cents: 18_000, on: "2026-11-22",
                paid: [(5_500, "2026-12-20")]),
            try .fixture("new", person: "Ana Torres", cents: 100, on: "2026-12-01"),
        ])
        defer { observing.cancel() }
        let edited = try #require(model.edited)

        #expect(edited.direction.shortPaymentTitle(with: edited.person) == expected)
    }

    @Test("the debt with no note is named by its day")
    func namesLoanByDay() async throws {
        let (model, observing) = await openModel([
            try .fixture("concert", cents: 18_000, on: "2026-11-22", paid: [(5_500, "2026-12-20")])
        ])
        defer { observing.cancel() }

        #expect(model.edited?.loan.loan.name.text(today: model.today) == "Deuda del 22 nov")
    }

    @Test(
        "each value that is changed is a change, and putting it back by hand is none",
        arguments: EditedPaymentValue.allCases)
    func comparesWithStored(value: EditedPaymentValue) async throws {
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

        model.changeAmount(to: .zero)

        #expect(model.edited?.amount.cents == 5_500)
    }

    @Test("\"Dejar como estaba\" puts every value back")
    func forgetsChanges() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }
        let stored = model.edited
        for value in EditedPaymentValue.allCases { try value.change(model) }
        model.closeNote()

        model.forgetChanges()

        #expect(model.edited == stored)
        #expect(model.noteText.isEmpty)
    }

    @Test("a note that does not fit is refused whole, until it is closed")
    func refusesLongNote() async throws {
        let (model, observing) = await openModel(try AnaLoans.both())
        defer { observing.cancel() }

        model.changeNote(to: String(repeating: "a", count: 121))
        #expect(model.isNoteRefused)
        #expect(!model.hasChanges)
        model.closeNote()

        #expect(!model.isNoteRefused)
    }

    private func openModel(_ stored: [LoanWithPayments]) async -> (EditPaymentModel, Task<Void, Never>) {
        let model = fixture.makeEditPaymentModel(loans: fixture.makeRepository(stored))
        return (model, await model.open())
    }
}

/// Each value that the page of the Payment for the concert can change.
enum EditedPaymentValue: CaseIterable {
    case amount, method, day, note

    func change(_ model: EditPaymentModel) throws {
        switch self {
        case .amount: model.changeAmount(to: try Amount(cents: 6_000))
        case .method: model.pick(.transfer)
        case .day: model.pickDay(try .fixture("2026-12-21"))
        case .note: model.changeNote(to: "Yape")
        }
    }

    func putBack(_ model: EditPaymentModel) throws {
        switch self {
        case .amount: model.changeAmount(to: try Amount(cents: 5_500))
        case .method: model.pick(.cash)
        case .day: model.pickDay(try .fixture("2026-12-20"))
        case .note: model.changeNote(to: "")
        }
    }
}
