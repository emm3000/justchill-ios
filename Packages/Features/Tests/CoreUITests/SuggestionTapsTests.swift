import CoreDomain
import Testing

@testable import CoreUI

/// `docs/product/accounts.md`, "Adding one".
struct SuggestionTapsTests {
    private let plin: SuggestedAccount
    private let bbva: SuggestedAccount
    private let account = Account(id: AccountID("new"), name: "Plin", type: .wallet)

    init() throws {
        let suggested = [Account]().missingSuggestions
        plin = try #require(suggested.first { $0.name == "Plin" })
        bbva = try #require(suggested.first { $0.name == "BBVA" })
    }

    @Test("the same one starts once, while it is added and after it")
    func startsOnce() {
        var taps = SuggestionTaps()

        let first = taps.start(plin)
        let whileAdding = taps.start(plin)
        taps.finish(plin, as: .added(account))
        let afterwards = taps.start(plin)

        #expect([first, whileAdding, afterwards] == [true, false, false])
        #expect(taps.tapped == [plin])
        #expect(!taps.isAdding)
    }

    @Test(
        "one that was not added can be tapped again", arguments: [SuggestionOutcome.failed, .alreadyThere, .cancelled])
    func startsAgain(outcome: SuggestionOutcome) {
        var taps = SuggestionTaps()
        _ = taps.start(plin)

        taps.finish(plin, as: outcome)

        #expect(taps.tapped.isEmpty)
        #expect(taps.hasFailed == (outcome == .failed))
        let startsAgain = taps.start(plin)
        #expect(startsAgain)
    }

    @Test("a failure outlives another one that ends well, and leaves with the next tap")
    func keepsFailure() {
        var taps = SuggestionTaps()
        _ = taps.start(plin)
        _ = taps.start(bbva)

        taps.finish(plin, as: .failed)
        taps.finish(bbva, as: .added(account))
        #expect(taps.hasFailed)
        _ = taps.start(plin)

        #expect(!taps.hasFailed)
    }
}
