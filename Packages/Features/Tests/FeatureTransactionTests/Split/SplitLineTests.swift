import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct SplitLineTests {
    private let fixture: SplitFixture

    init() throws {
        fixture = try SplitFixture()
    }

    @Test("with nobody added there is nothing to say and nothing to save")
    func saysNothing() async throws {
        let (model, observing) = try await open()
        defer { observing.cancel() }

        #expect(model.line == nil)
        #expect(model.split == nil)
    }

    @Test("with somebody added it says what they will owe, and with which Account it was paid")
    func saysReady() async throws {
        let (model, observing) = try await open()
        defer { observing.cancel() }
        model.add("Ana")

        let split = try #require(model.split)
        #expect(split.owed.cents == 4_000)
        #expect(model.line == .ready(split, liveAccountName: "Yape"))
    }

    @Test("a deleted Account is not named")
    func namesNoAccount() async throws {
        let (model, observing) = try await open(accounts: InMemoryAccountRepository(accounts: []))
        defer { observing.cancel() }
        model.add("Ana")

        #expect(model.line == .ready(try #require(model.split), liveAccountName: nil))
    }

    @Test("a name typed and not added goes before what can be done")
    func saysNameNotAdded() async throws {
        let (model, observing) = try await open()
        defer { observing.cancel() }
        model.add("Ana")
        model.changeName(to: " María ")

        #expect(model.line == .nameNotAdded("María"))
        #expect(model.split == nil)
    }

    @Test("with nobody added, a name typed is still to be added")
    func saysFirstNameNotAdded() async throws {
        let (model, observing) = try await open()
        defer { observing.cancel() }
        model.changeName(to: "María")

        #expect(model.line == .nameNotAdded("María"))
    }

    @Test("a refusal goes before a name not added")
    func saysRefusalFirst() async throws {
        let (model, observing) = try await open()
        defer { observing.cancel() }
        model.add("Ana", "Beto")
        try model.changeShare(of: "Ana", cents: 8_001)
        model.changeName(to: "María")

        #expect(model.line == .sharesAboveSpend(by: try Amount(cents: 1)))
        try model.changeShare(of: "Ana", cents: 8_000)
        #expect(model.line == .zeroShare)
        model.remove(PersonKey("Beto"))
        #expect(model.line == .zeroOwnShare)
    }

    @Test("a Movement that is no longer a Spend cannot be split")
    func refusesIncome() async throws {
        let (model, observing) = try await open(stored: fixture.makeLunch(.income))
        defer { observing.cancel() }

        #expect(model.line == .notASpend)
    }

    private func open(
        stored: Movement? = nil, accounts: (any AccountRepository)? = nil
    ) async throws -> (SplitModel, Task<Void, Never>) {
        let movements = InMemoryMovementRepository(movements: [try stored ?? fixture.makeLunch()])
        let model = try fixture.makeModel(movements: movements, accounts: accounts)
        return (model, await model.open())
    }
}
