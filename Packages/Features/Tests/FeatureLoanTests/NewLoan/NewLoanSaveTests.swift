import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// A tap on a Person saves the debt. `docs/product/debts.md`, "The pad of a new debt" and "Day and hour of a save".
@Suite(.timeLimit(.minutes(1)))
struct NewLoanSaveTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it saves the Amount lent to that Person, now, with no note and no Interest")
    func savesUntouched() async throws {
        let loans = fixture.makeRepository()
        let model = fixture.makeNewLoanModel(loans: loans)
        model.type(.five, .zero)

        let saved = await model.save(with: fixture.ana)

        let stored = try #require(loans.stored.loans.first?.loan)
        #expect(loans.stored.loans.count == 1)
        #expect(saved == stored)
        #expect(stored.direction == .lent)
        #expect(stored.person == fixture.ana)
        #expect(stored.principal.cents == 5_000)
        #expect(stored.interest == .none)
        #expect(stored.note.isEmpty)
        #expect(try stored.lentAt == .fixture("2026-12-28 12:00:00"))
    }

    @Test("it saves the direction, the day, the note and the Interest that were chosen")
    func savesDetails() async throws {
        let model = fixture.makeNewLoanModel()
        model.type(.two, .zero, .zero)
        model.change(to: .borrowed)
        model.pickDay(try .fixture("2026-12-27"))
        model.changeNote(to: "  Pasajes ")
        model.changeInterest(to: "7.5")

        let saved = try #require(await model.save(with: fixture.ana))

        #expect(saved.direction == .borrowed)
        #expect(saved.principal.cents == 20_000)
        #expect(saved.interest.basisPoints == 750)
        #expect(saved.totalDue.cents == 21_500)
        #expect(saved.note == "Pasajes")
        #expect(try saved.lentAt == .fixture("2026-12-27 12:00:00"))
    }

    @Test("the direction changes nothing of what was typed")
    func keepsWhatWasTyped() throws {
        let model = fixture.makeNewLoanModel()
        model.type(.five)
        model.pickDay(try .fixture("2026-12-27"))
        model.changeNote(to: "Pasajes")
        model.changeInterest(to: "10")

        model.change(to: .borrowed)

        #expect(model.direction == .borrowed)
        #expect(model.typedAmount.shown == "5")
        #expect(try model.day == .fixture("2026-12-27"))
        #expect(model.noteText == "Pasajes")
        #expect(model.typedInterest.interest.basisPoints == 1_000)
    }

    @Test("of two quick taps, only the first saves, and meanwhile nothing else can be changed")
    func savesFirstOfTwoTaps() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let loans = fixture.makeRepository(writeGate: gate)
        let model = fixture.makeNewLoanModel(loans: loans)
        let today = model.day
        model.type(.five)

        let firstTap = Task { await model.save(with: fixture.ana) }
        await model.wait { !$0.acceptsTaps }
        #expect(await model.save(with: Person(name: "Luis", key: PersonKey("Luis"))) == nil)
        #expect(await model.saveWithTypedName() == nil)
        #expect(!model.openOtherPerson())
        model.type(.one)
        model.clear()
        model.change(to: .borrowed)
        model.pickDay(try .fixture("2026-12-01"))
        model.changeNote(to: "Pasajes")
        model.changeInterest(to: "10")
        model.changeName(to: "Luis")
        opening.finish()

        #expect(await firstTap.value?.person == fixture.ana)
        #expect(loans.stored.loans.map(\.loan.person) == [fixture.ana])
        #expect(model.typedAmount.shown == "5")
        #expect(model.direction == .lent)
        #expect(model.day == today)
        #expect(model.noteText.isEmpty)
        #expect(model.typedInterest.interest == .none)
        #expect(model.typedName.isEmpty)
    }

    @Test("after a save every tap is ignored until the pad is gone")
    func ignoresTapsAfterSave() async {
        let loans = fixture.makeRepository()
        let model = fixture.makeNewLoanModel(loans: loans)
        model.type(.five)
        _ = await model.save(with: fixture.ana)

        #expect(await model.save(with: fixture.ana) == nil)
        #expect(!model.acceptsTaps)
        #expect(loans.stored.loans.count == 1)
    }

    @Test("after a failed save, with everything still typed, a tap tries again")
    func triesAgain() async {
        let loans = fixture.makeRepository(writeFailure: .storageFailure)
        let model = fixture.makeNewLoanModel(loans: loans)
        model.type(.five)
        model.changeNote(to: "Pasajes")
        #expect(await model.save(with: fixture.ana) == nil)
        #expect(model.acceptsTaps)
        loans.stopFailing()

        let saved = await model.save(with: fixture.ana)

        #expect(saved?.principal.cents == 500)
        #expect(saved?.note == "Pasajes")
    }

    @Test("a save cancelled half way is no failure, and the pad takes taps again")
    func forgetsCancelledSave() async {
        let model = fixture.makeNewLoanModel(loans: fixture.makeRepository(writeFailure: .storageFailure))
        model.type(.five)

        let tap = Task { await model.save(with: fixture.ana) }
        tap.cancel()

        #expect(await tap.value == nil)
        #expect(model.prompt == .askPerson)
        #expect(model.acceptsTaps)
    }

    @Test(
        "saved past midnight, an untouched day is the new one and a picked day stays",
        arguments: [(nil, "2026-12-29 00:05:00"), ("2026-12-28", "2026-12-28 00:05:00")])
    func datesSave(picked: String?, expected: String) async throws {
        // 28 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2026-12-29T04:59:00Z")
        let model = fixture.makeNewLoanModel(loans: fixture.makeRepository(clock: clock), clock: clock)
        model.type(.five)
        if let picked { model.pickDay(try .fixture(picked)) }

        try clock.move(to: "2026-12-29T05:05:00Z")
        let saved = await model.save(with: fixture.ana)

        #expect(try saved?.lentAt == .fixture(expected))
    }

    @Test("past midnight an untouched day is the new today")
    func movesToday() throws {
        let clock = try MovableClock("2026-12-29T04:59:00Z")
        let model = fixture.makeNewLoanModel(clock: clock)

        try clock.move(to: "2026-12-29T05:00:00Z")
        model.dayChanged()

        #expect(try model.today == .fixture("2026-12-29"))
        #expect(model.day == model.today)
    }

    @Test("a note that does not fit is refused, and closing it removes its outer spaces")
    func typesNote() {
        let model = fixture.makeNewLoanModel()
        model.changeNote(to: " Pasajes ")

        model.changeNote(to: String(repeating: "a", count: 121))
        #expect(model.isNoteRefused)
        #expect(model.noteText == " Pasajes ")

        model.closeNote()
        #expect(!model.isNoteRefused)
        #expect(model.noteText == "Pasajes")
    }

    @Test("closing the Interest keeps the percentage, as it is shown everywhere")
    func closesInterest() {
        let model = fixture.makeNewLoanModel()
        model.changeInterest(to: "7,50")
        model.changeInterest(to: "750")
        #expect(model.typedInterest.isAboveHighest)

        model.closeInterest()

        #expect(model.typedInterest == TypedInterest(Interest(stored: 750)))
    }

    @Test("above 100% the refusal stays while the field goes back to the text it had")
    func keepsInterestRefusal() {
        let model = fixture.makeNewLoanModel()
        model.changeInterest(to: "10")
        model.changeInterest(to: "101")

        model.changeInterest(to: "10")

        #expect(model.typedInterest.isAboveHighest)
    }

    @Test(
        "the detail of the Interest shows the percentage, or its name when there is none",
        arguments: [
            (0, "Interés", "Agregar interés", ""), (750, "7.5%", "Interés: 7.5%", "Cambiar el interés"),
        ])
    func showsInterest(basisPoints: Int, text: String, spoken: String, hint: String) {
        let detail = PadDetail.interest(Interest(stored: basisPoints)) {}

        #expect(detail.text == text)
        #expect(detail.spokenText == spoken)
        #expect(detail.hint == hint)
    }

    @Test(
        "the message says the Principal and which way the money went",
        arguments: [
            (LoanDirection.lent, "Guardaste S/\u{00A0}200.00 que le prestaste a Ana Torres"),
            (.borrowed, "Guardaste S/\u{00A0}200.00 que te prestó Ana Torres"),
        ])
    func saysSaved(direction: LoanDirection, expected: String) throws {
        let loan = try LoanWithPayments.fixture(
            "a", direction, cents: 20_000, interest: Interest(stored: 750), totalDue: 21_500, on: "2026-12-28"
        ).loan

        #expect(SavedLoanText(loan).text == expected)
    }

    @Test("a Person says what the tap saves, and with no Amount only the name")
    func speaksPerson() throws {
        let amount = try Amount(cents: 5_000)

        #expect(
            fixture.ana.spokenName(saving: amount, .lent)
                == "Guardar S/\u{00A0}50.00 que le prestaste a Ana Torres")
        #expect(
            fixture.ana.spokenName(saving: amount, .borrowed) == "Guardar S/\u{00A0}50.00 que te prestó Ana Torres")
        #expect(fixture.ana.spokenName(saving: .zero, .lent) == "Ana Torres")
    }
}
