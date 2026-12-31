import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// The table of states in `docs/product/search.md`.
@Suite(.timeLimit(.minutes(1)))
struct SearchStatesTests {
    private let fixture: SearchFixture

    init() throws {
        fixture = try SearchFixture()
    }

    @Test("with no word and no filter nothing is asked")
    func startsWithNothingAsked() {
        #expect(fixture.makeModel().phase == .nothingAsked)
    }

    @Test("a word of only spaces asks nothing")
    func ignoresSpaces() {
        let model = fixture.makeModel()
        model.typedText = "  "

        #expect(model.phase == .nothingAsked)
    }

    @Test("the first word is reading until its answer comes")
    func readsFirstWord() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        #expect(model.phase == .reading)

        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        #expect(model.foundIDs == ["1", "4", "6"])
    }

    @Test("what was found stays while something else is read")
    func keepsResultsWhileReading() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        model.typedText = "cafe"
        #expect(model.foundIDs == ["1", "4", "6"])

        await model.wait { $0.foundIDs == ["2"] }
    }

    @Test("an answer to an earlier search never shows under a later one")
    func dropsEarlierAnswer() async throws {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let earlier = Task { await model.observe() }
        await model.wait { $0.found != nil }
        model.typedText = "cafe"

        fixture.repository.deleteElsewhere(MovementID("4"))
        await earlier.value

        #expect(model.foundIDs == ["1", "4", "6"])
    }

    @Test("when everything is cleared the results leave at once")
    func clearsAtOnce() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        model.typedText = ""

        #expect(model.phase == .nothingAsked)
    }

    @Test("what was found before everything was cleared does not come back with the next word")
    func forgetsCleared() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let earlier = Task { await model.observe() }
        await model.wait { $0.found != nil }
        earlier.cancel()

        model.typedText = ""
        await model.observe()
        model.typedText = "cafe"

        #expect(model.phase == .reading)
    }

    @Test("a first read that fails says so")
    func failsFirstRead() async throws {
        let model = try SearchFixture(ledgerFailure: .storageFailure).makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.phase == .failed }
    }

    @Test("when the same search fails later, what was found stays with a notice")
    func keepsResultsAfterFailure() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        fixture.repository.failLedgerReads(with: .storageFailure)
        await model.wait { $0.isOutdated }

        #expect(model.foundIDs == ["1", "4", "6"])
    }

    @Test("a failure never leaves the results of one search under another")
    func dropsResultsOfAnotherSearch() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }

        fixture.repository.failNextLedgerReads(with: .storageFailure)
        model.typedText = "cafe"

        await model.wait { $0.phase == .failed }
    }

    @Test("another word after a failure is a new search")
    func leavesFailure() async throws {
        let model = try SearchFixture(ledgerFailure: .storageFailure).makeModel()
        model.typedText = "taxi"
        await model.observe()
        #expect(model.phase == .failed)

        model.typedText = "cafe"

        #expect(model.phase == .reading)
    }

    @Test("«Reintentar» reads the same search again")
    func readsAgain() async throws {
        let fixture = try SearchFixture(ledgerFailure: .storageFailure)
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.phase == .failed }

        fixture.repository.stopFailing()
        model.readAgain()
        #expect(model.phase == .reading)

        await model.wait { $0.foundIDs == ["1", "4", "6"] }
    }

    @Test("coming back after a failure reads again")
    func comesBackAfterFailure() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }
        fixture.repository.failLedgerReads(with: .storageFailure)
        await model.wait { $0.isOutdated }

        model.comeBack()

        await model.wait { !$0.isOutdated }
        #expect(model.foundIDs == ["1", "4", "6"])
    }

    @Test("a «Reintentar» that fails again counts as another failure, and what was found stays")
    func countsFailures() async {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }
        fixture.repository.failLedgerReads(with: .storageFailure)
        await model.wait { $0.failedReads == 1 }

        fixture.repository.failNextLedgerReads(with: .storageFailure)
        model.readAgain()
        await model.wait { $0.failedReads == 2 }

        #expect(model.isOutdated)
    }

    @Test("coming back with nothing wrong reads nothing again")
    func comesBackQuietly() {
        let model = fixture.makeModel()
        let request = model.readRequest

        model.comeBack()

        #expect(model.readRequest == request)
    }

    @Test("at midnight the names of the days change")
    func changesDay() async throws {
        let clock = try MovableClock("2026-12-27T23:59:59Z")
        let model = fixture.makeModel(clock: clock)
        model.typedText = "centro"
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.found != nil }
        let found = try #require(model.found)
        let taxi = try #require(found.months.first?.movements.first)
        #expect(taxi.foundLine(by: found.filter, today: model.today) == "Hoy · Transporte · Efectivo")

        try clock.move(to: "2026-12-28T00:00:00Z")
        model.dayChanged()

        #expect(
            taxi.foundLine(by: found.filter, today: model.today) == "Ayer, domingo 27 · Transporte · Efectivo")
    }
}
