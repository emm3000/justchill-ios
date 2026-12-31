import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// Choosing the Month that Inicio shows. Today is 27 December 2026.
@Suite(.timeLimit(.minutes(1)))
struct HomeMonthChoiceTests {
    private let fixture: HomeFixture
    private let movements: InMemoryMovementRepository
    private let october: Month
    private let november: Month
    private let december: Month

    init() throws {
        fixture = try HomeFixture()
        movements = fixture.makeRepository(
            try fixture.makeMovement(cents: 148_000, month: 10, day: 5),
            try fixture.makeMovement(cents: 159_000, month: 11, day: 20),
            try fixture.makeMovement(cents: 1_250, month: 12, day: 1)
        )
        october = try Month(year: 2026, month: 10)
        november = try Month(year: 2026, month: 11)
        december = try Month(year: 2026, month: 12)
    }

    @Test("a Month that is chosen is shown with its own figure")
    func showsChosenMonth() async throws {
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        model.show(november)
        await model.wait { $0.ledger?.month == november }

        #expect(model.month == november)
        #expect(model.answer?.spend == (try Amount(cents: 159_000)))
        #expect(model.answer?.isClosed == true)
    }

    @Test("the figures of the Month before leave the screen as soon as another is chosen")
    func hidesOldFigures() async {
        let model = await makeReadModel()

        model.show(november)

        #expect(model.phase == .loading)
    }

    @Test("choosing the Month that is already shown keeps it on screen")
    func keepsSameMonth() async {
        let model = await makeReadModel()
        let request = model.readRequest

        model.show(december)

        #expect(model.ledger?.month == december)
        #expect(model.readRequest == request)
    }

    @Test("going to another Month and back at once reads again")
    func readsAgainAfterGoingAndComingBack() async {
        let model = await makeReadModel()
        let request = model.readRequest

        model.show(november)
        model.show(december)

        #expect(model.readRequest != request)
    }

    @Test("the current Month is the way back from a closed one")
    func returnsToCurrentMonth() async throws {
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        model.show(november)
        await model.wait { $0.ledger?.month == november }

        model.show(december)
        await model.wait { $0.ledger?.month == december }

        #expect(model.answer?.spend == (try Amount(cents: 1_250)))
    }

    @Test("coming back to Inicio keeps the closed Month that was chosen")
    func keepsChosenMonthOnReturn() async {
        let model = await makeReadModel()
        model.show(november)

        model.comeBack()

        #expect(model.month == november)
    }

    @Test("a save in November shows November")
    func showsMonthOfSave() async throws {
        let model = await makeReadModel()

        model.showMonth(of: try fixture.makeMovement(cents: 900, month: 11, day: 3))

        #expect(model.month == november)
    }

    @Test("a save today shows the current Month, from a closed one")
    func showsCurrentMonthAfterSave() async throws {
        let model = await makeReadModel()
        model.show(november)

        model.showMonth(of: try fixture.makeMovement(cents: 900, month: 12, day: 27))

        #expect(model.month == december)
    }

    @Test("the Months from the first Movement to the current one are offered")
    func offersMonths() async {
        let model = await makeReadModel()

        #expect(model.monthsOffered == [october, november, december])
    }

    @Test("before the first read no Month is offered")
    func offersNothingBeforeReading() {
        #expect(fixture.makeModel(movements: movements).monthsOffered.isEmpty)
    }

    @Test("with nothing noted ever no Month is offered")
    func offersNothingWithNothingNoted() async {
        let model = fixture.makeModel(movements: fixture.makeRepository())
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.ledger != nil }

        #expect(model.monthsOffered.isEmpty)
    }

    @Test("the Months stay on offer while another one is being read")
    func offersMonthsWhileReading() async {
        let model = await makeReadModel()

        model.show(november)

        #expect(model.phase == .loading)
        #expect(model.monthsOffered == [october, november, december])
    }

    @Test("with a Month that could not be read another one can still be chosen")
    func choosesAnotherAfterFailure() async throws {
        let model = await makeReadModel()
        movements.failNextLedgerReads(with: .storageFailure)
        model.show(november)
        await model.observe()
        #expect(model.phase == .failed)
        #expect(model.monthsOffered == [october, november, december])

        movements.stopFailing()
        model.show(october)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        #expect(model.answer?.spend == (try Amount(cents: 148_000)))
    }

    @Test("deleting the last Movement of the ledger, on a closed Month, returns to the current one")
    func returnsWhenLedgerEmpties() async throws {
        let onlyMovement = try fixture.makeMovement(cents: 159_000, month: 11, day: 20)
        let movements = fixture.makeRepository(onlyMovement)
        let model = fixture.makeModel(movements: movements)
        model.show(november)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        movements.deleteElsewhere(onlyMovement.id)
        await model.wait { $0.ledger != nil && $0.answer == nil }

        #expect(model.month == december)
        #expect(model.ledger?.month == december)
        #expect(model.monthsOffered.isEmpty)
    }

    @Test("deleting the last Movement of a closed Month stays on it while other Months have some")
    func staysWhenOnlyTheMonthEmpties() async throws {
        let model = fixture.makeModel(movements: movements)
        model.show(november)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        movements.deleteElsewhere(try fixture.makeMovement(cents: 159_000, month: 11, day: 20).id)
        await model.wait { $0.ledger?.listed.isEmpty == true }

        #expect(model.ledger?.month == november)
        #expect(model.monthsOffered == [october, november, december])
    }

    /// Showing December. Nobody is reading when it returns.
    private func makeReadModel() async -> HomeModel {
        let model = fixture.makeModel(movements: movements)
        let reading = Task { await model.observe() }
        await model.wait { $0.ledger != nil }
        reading.cancel()
        await reading.value
        return model
    }
}
