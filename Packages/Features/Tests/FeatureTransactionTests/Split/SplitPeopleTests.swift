import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct SplitPeopleTests {
    private let fixture: SplitFixture
    private let model: SplitModel

    init() throws {
        fixture = try SplitFixture()
        model = try fixture.makeModel(movements: InMemoryMovementRepository(movements: [fixture.makeLunch()]))
    }

    @Test("a name added goes last, with an equal Share, and empties the field")
    func addsTyped() async {
        let observing = await model.open()
        defer { observing.cancel() }

        model.add("Beto", " Caro ")

        #expect(model.names == ["Beto", "Caro"])
        #expect(model.shares == [2_666, 2_666, 2_668])
        #expect(model.typedName.isEmpty)
    }

    @Test("a name already known goes in as it is written there")
    func addsKnownName() async {
        let observing = await model.open()
        defer { observing.cancel() }

        model.add("ana torres")

        #expect(model.names == ["Ana Torres"])
    }

    @Test(
        "a name that takes part already is refused under the field, and stays typed",
        arguments: [("ana torres", SplitNameRefusal.alreadyIn), ("tu", .personIsUser)])
    func refusesName(name: String, refusal: SplitNameRefusal) async {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana Torres")

        model.add(name)

        #expect(model.nameRefusal == refusal)
        #expect(model.typedName == name)
        #expect(model.names == ["Ana Torres"])
        #expect(model.line == nil)
        #expect(model.split == nil)
    }

    @Test("the same name refused twice is two refusals")
    func countsRefusals() async {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("tu")

        model.addTyped()

        #expect(model.refusedNames == 2)
    }

    @Test("a refusal leaves when the name changes")
    func forgetsRefusal() async {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("tu")

        model.changeName(to: "tul")

        #expect(model.nameRefusal == nil)
        #expect(model.line == .nameNotAdded("tul"))
    }

    @Test("a blank name is not added")
    func ignoresBlank() async {
        let observing = await model.open()
        defer { observing.cancel() }

        model.add("  ")

        #expect(model.names.isEmpty)
        #expect(model.nameRefusal == nil)
        #expect(!model.hasChanges)
    }

    @Test("a refusal leaves when the Person it was about is taken out")
    func forgetsRefusalOfTakenOut() async {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana", "ana")

        model.remove(PersonKey("Ana"))

        #expect(model.nameRefusal == nil)
        #expect(model.line == .nameNotAdded("ana"))
    }

    @Test("a tap on somebody known adds them, with the field empty")
    func addsKnown() async throws {
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeName(to: "ana")
        let ana = try #require(model.contents?.knownPeople.first)
        try #require(!ana.isIn)

        model.toggle(ana.person)
        #expect(model.names == ["Ana Torres"])
        #expect(model.typedName.isEmpty)
        #expect(model.contents?.knownPeople.map(\.isIn) == [true])
    }

    @Test("a tap on somebody known who takes part takes them out")
    func takesKnownOut() async throws {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana Torres")
        let ana = try #require(model.contents?.knownPeople.first)
        try #require(ana.isIn)

        model.toggle(ana.person)

        #expect(model.names.isEmpty)
    }

    @Test("the known people are those of Lent first, never \"Tú\", and typing leaves those that match")
    func offersKnown() async throws {
        let loans = fixture.makeLoans([
            try .fixture("rosa", .borrowed, person: "Rosa", cents: 90_000, on: "2026-12-01"),
            try .fixture("tu", person: "Tú", cents: 100, on: "2026-12-01"),
            try .fixture("luis", person: "Luis", cents: 100, on: "2026-12-01"),
        ])
        let model = try fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [fixture.makeLunch()]), loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.contents?.knownPeople.map(\.person.name) == ["Luis", "Rosa"])
        model.changeName(to: "ROS")
        #expect(model.contents?.knownPeople.map(\.person.name) == ["Rosa"])
    }

    @Test("taking somebody out gives their Share back to the rest, and the changed ones stay")
    func takesOut() async throws {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana", "Beto", "Caro")
        try model.changeShare(of: "Ana", cents: 1_000)
        #expect(model.shares == [1_000, 2_333, 2_333, 2_334])

        model.remove(PersonKey("Caro"))
        #expect(model.shares == [1_000, 3_500, 3_500])

        model.makeSharesEqual()
        #expect(model.shares == [2_666, 2_666, 2_668])
    }

    @Test("a Share at zero keeps what there was")
    func ignoresZeroShare() async throws {
        let observing = await model.open()
        defer { observing.cancel() }
        model.add("Ana")
        try model.changeShare(of: "Ana", cents: 1_000)

        model.changeShare(of: PersonKey("Ana"), to: .zero)

        #expect(model.shares == [1_000, 7_000])
    }

    @Test("leaving loses something with somebody added or with a name typed")
    func hasChanges() async {
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(!model.hasChanges)

        model.changeName(to: "Ana")
        #expect(model.hasChanges)

        model.addTyped()
        #expect(model.hasChanges)

        model.remove(PersonKey("Ana"))
        #expect(!model.hasChanges)
    }
}
