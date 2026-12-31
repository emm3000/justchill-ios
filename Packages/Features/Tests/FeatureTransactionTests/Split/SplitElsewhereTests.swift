import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct SplitElsewhereTests {
    private let fixture: SplitFixture
    private let movements: InMemoryMovementRepository

    init() throws {
        fixture = try SplitFixture()
        movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
    }

    @Test("with somebody added, a change is said and works the equal Shares out again")
    func saysChange() async throws {
        let (model, observing) = try await openWithAna()
        defer { observing.cancel() }

        movements.changeElsewhere(try fixture.makeLunch(cents: 9_000))
        await model.wait { $0.line == .spendChanged }

        #expect(model.shares == [4_500, 4_500])
        #expect(model.split == nil)
    }

    @Test("the text of a change goes before every refusal")
    func saysChangeFirst() async throws {
        let (model, observing) = try await openWithAna()
        defer { observing.cancel() }
        try model.changeShare(of: "Ana", cents: 8_000)

        movements.changeElsewhere(try fixture.makeLunch(cents: 7_000))
        await model.wait { $0.contents?.spend.amount.cents == 7_000 }

        #expect(model.line == .spendChanged)
        #expect(model.shares == [8_000, 0])
        model.reviewShares()
        #expect(model.line == .sharesAboveSpend(by: try Amount(cents: 1_000)))
    }

    @Test("a change in another field is said too")
    func saysOtherChange() async throws {
        let (model, observing) = try await openWithAna()
        defer { observing.cancel() }

        movements.changeElsewhere(try fixture.makeLunch(note: "Cena"))
        await model.wait { $0.contents?.name == "Cena" }

        #expect(model.line == .spendChanged)
    }

    @Test("with nobody added nothing is said, also after adding somebody")
    func saysNothingAlone() async throws {
        let model = try fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        movements.changeElsewhere(try fixture.makeLunch(cents: 9_000))
        await model.wait { $0.contents?.spend.amount.cents == 9_000 }
        #expect(model.line == nil)
        model.add("Ana")

        #expect(model.split != nil)
    }

    enum Touch: CaseIterable {
        case add, takeOut, look, change, makeEqual
    }

    @Test("each way of touching the Split clears the text", arguments: Touch.allCases)
    func clearsText(touch: Touch) async throws {
        let (model, observing) = try await openWithAna()
        defer { observing.cancel() }
        model.add("Beto")
        movements.changeElsewhere(try fixture.makeLunch(cents: 9_000))
        await model.wait { $0.line == .spendChanged }

        switch touch {
        case .add: model.add("Caro")
        case .takeOut: model.remove(PersonKey("Beto"))
        case .look: model.reviewShares()
        case .change: try model.changeShare(of: "Ana", cents: 1_000)
        case .makeEqual: model.makeSharesEqual()
        }

        #expect(model.split != nil)
    }

    @Test("typing a name does not clear the text")
    func keepsTextWhileTyping() async throws {
        let (model, observing) = try await openWithAna()
        defer { observing.cancel() }
        movements.changeElsewhere(try fixture.makeLunch(cents: 9_000))
        await model.wait { $0.line == .spendChanged }

        model.changeName(to: "Be")

        #expect(model.line == .spendChanged)
    }

    @Test("a change that arrives after a refused save is said, and nothing was written")
    func saysRefusedSave() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()], writeGate: gate)
        let model = try fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana")
        let saving = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }

        movements.changeElsewhere(try fixture.makeLunch(cents: 9_000))
        opening.finish()

        #expect(await saving.value == nil)
        #expect(model.line == .spendChanged)
        await model.wait { $0.contents?.spend.amount.cents == 9_000 }
        #expect(movements.splitLoans.isEmpty)
    }

    @Test("a Spend deleted elsewhere closes the page")
    func isGone() async throws {
        let (model, observing) = try await openWithAna()
        defer { observing.cancel() }

        movements.deleteElsewhere(MovementID("lunch"))
        await model.wait { $0.phase == .gone }

        #expect(!model.hasChanges)
    }

    @Test("a Spend deleted while it saves closes the page")
    func isGoneWhileSaving() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()], writeGate: gate)
        let model = try fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana")
        let saving = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }

        movements.deleteElsewhere(MovementID("lunch"))
        opening.finish()

        #expect(await saving.value == nil)
        #expect(model.phase == .gone)
    }

    @Test("while the people are not read the page is loading, and nothing can be added")
    func isLoading() async throws {
        let model = try fixture.makeModel(movements: movements, loans: fixture.makeLoans([], withholdsLedger: true))
        let observing = model.readLikeTheScreen()
        defer { observing.cancel() }
        // Time for the other three reads, which change nothing that can be waited for.
        for _ in 0..<200 { await Task.yield() }
        model.add("Ana")

        #expect(model.phase == .loading)
        #expect(model.typedName.isEmpty)
        #expect(!model.hasChanges)
    }

    @Test("without the known people the page could not be read, and it is read again")
    func failsWithoutPeople() async throws {
        let loans = fixture.makeLoans([], ledgerFailure: .storageFailure)
        let model = try fixture.makeModel(movements: movements, loans: loans)
        let observing = model.readLikeTheScreen()
        defer { observing.cancel() }
        await model.wait { $0.phase == .failed }
        #expect(model.failedReads == 1)

        loans.stopFailing()
        model.readAgain()

        await model.wait { $0.contents != nil }
    }

    @Test("a later read that fails leaves the page as it was")
    func keepsPage() async throws {
        let loans = fixture.makeLoans([])
        let model = try fixture.makeModel(movements: movements, loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana")
        let shown = model.contents

        await failLaterRead(of: loans, in: model)

        #expect(model.contents == shown)
        #expect(model.failedReads == 0)
    }

    @Test("after a later read that fails, the next thing done reads again")
    func readsAgain() async throws {
        let loans = fixture.makeLoans([])
        let model = try fixture.makeModel(movements: movements, loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }

        await failLaterRead(of: loans, in: model)

        #expect(model.readAttempt == 2)
    }

    private func failLaterRead(of loans: InMemoryLoanRepository, in model: SplitModel) async {
        loans.failLedgerReads(with: .storageFailure)
        // The failure shows in nothing but the read that the next change asks for.
        while model.readAttempt == 1 {
            await Task.yield()
            model.reviewShares()
        }
    }

    private func openWithAna() async throws -> (SplitModel, Task<Void, Never>) {
        let model = try fixture.makeModel(movements: movements)
        let observing = await model.open()
        model.add("Ana")
        return (model, observing)
    }
}
