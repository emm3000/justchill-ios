import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// "When it searches" in `docs/product/search.md`.
@Suite(.timeLimit(.minutes(1)))
struct SearchPauseTests {
    private let fixture: SearchFixture

    init() throws {
        fixture = try SearchFixture()
    }

    @Test("typing quickly searches once, a quarter of a second after the last change")
    func searchesOnce() async {
        let pause = HeldPause()
        let model = fixture.makeModel(pause: pause.wait)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        for (index, text) in ["t", "ta", "taxi"].enumerated() {
            model.typedText = text
            await pause.waitUntilAsked(index + 1)
        }
        #expect(fixture.repository.askedFilters.isEmpty)

        pause.end()
        await model.wait { $0.found != nil }

        #expect(fixture.repository.askedFilters == [MovementFilter(word: FilterWord("taxi"))])
        #expect(pause.asked == Array(repeating: .seconds(0.25), count: 3))
    }

    @Test("the fake keeps a pause held when the one before it is cancelled")
    func holdsEachPause() async {
        let pause = HeldPause()
        let first = Task { try await pause.wait(.zero) }
        await pause.waitUntilAsked(1)
        var hasSecondEnded = false
        let second = Task {
            try await pause.wait(.zero)
            hasSecondEnded = true
        }
        await pause.waitUntilAsked(2)

        first.cancel()
        _ = await first.result
        let third = Task { try await pause.wait(.zero) }
        await pause.waitUntilAsked(3)
        third.cancel()
        _ = await third.result
        #expect(!hasSecondEnded)

        pause.end()
        _ = await second.result
        #expect(hasSecondEnded)
    }

    @Test("with only filters it searches at once")
    func searchesFiltersAtOnce() async {
        let pause = HeldPause()
        let model = fixture.makeModel(pause: pause.wait)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        model.toggle(SearchExample.transport.id)
        await model.wait { $0.foundIDs == ["1", "4"] }

        #expect(pause.asked.isEmpty)
    }

    @Test("a space added at the end asks the same")
    func ignoresLastSpace() {
        let model = fixture.makeModel()
        model.typedText = "taxi"
        let request = model.readRequest

        model.typedText = "taxi "

        #expect(model.readRequest == request)
    }

    @Test("coming back to a search that was answered does not wait again")
    func readsAnsweredAtOnce() async {
        let pause = HeldPause()
        pause.end()
        let model = fixture.makeModel(pause: pause.wait)
        model.typedText = "taxi"
        let first = Task { await model.observe() }
        await model.wait { $0.found != nil }
        first.cancel()

        fixture.repository.deleteElsewhere(MovementID("4"))
        let second = Task { await model.observe() }
        defer { second.cancel() }
        await model.wait { $0.foundIDs == ["1", "6"] }

        #expect(pause.asked.count == 1)
    }
}
