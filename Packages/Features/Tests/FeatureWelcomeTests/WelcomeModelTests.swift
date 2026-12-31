import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureWelcome

/// `docs/product/first-open.md`, "The rules" and its worked examples. A new model with the same store is the app opened
/// again.
@Suite(.timeLimit(.minutes(1)))
struct WelcomeModelTests {
    private let store: WelcomeStore

    init() throws {
        store = WelcomeStore(defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
    }

    @Test("a new install opens on the welcome")
    func showsOnNewInstall() async {
        let model = await openApp()

        #expect(model.phase == .showing)
        #expect(!store.isSeen)
    }

    @Test("until the ledger is read, nothing is decided and nothing can be started")
    func waitsForTheLedger() async {
        let snapshots = InMemorySnapshotRepository()
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        snapshots.holdReads(until: gate)
        let model = WelcomeModel(store: store, snapshots: snapshots)
        let deciding = Task { await model.decide() }
        await snapshots.waitForRead()

        #expect(model.phase == .deciding)
        #expect(!model.startNoting())
        #expect(!store.isSeen)

        continuation.finish()
        await deciding.value
        #expect(model.phase == .showing)
    }

    @Test("once seen, the app opens on Inicio with no wait, also over an untouched ledger")
    func skipsWhenSeen() {
        store.noteSeen()

        let model = WelcomeModel(store: store, snapshots: InMemorySnapshotRepository())

        #expect(model.phase == .over)
    }

    @Test("an earlier build with 40 Movements and no note opens on Inicio, and the note is written")
    func skipsTouchedLedger() async throws {
        let model = await openApp(ledger: try ledger(movements: 40))

        #expect(model.phase == .over)
        #expect(store.isSeen)
    }

    @Test("a ledger that could not be read opens on Inicio and notes nothing")
    func notesNothingUnread() async {
        let model = WelcomeModel(
            store: store, snapshots: InMemorySnapshotRepository(readFailure: .storageFailure))
        await model.decide()

        #expect(model.phase == .over)
        #expect(!store.isSeen)
    }

    @Test("a read that was cancelled decides nothing, and the next one does")
    func decidesAfterCancelledRead() async {
        let snapshots = InMemorySnapshotRepository(readFailure: .storageFailure)
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        snapshots.holdReads(until: gate)
        let model = WelcomeModel(store: store, snapshots: snapshots)
        let deciding = Task { await model.decide() }
        await snapshots.waitForRead()
        deciding.cancel()
        continuation.finish()
        await deciding.value
        #expect(model.phase == .deciding)

        snapshots.stopFailing()
        await model.decide()

        #expect(model.phase == .showing)
    }

    @Test("deciding again changes nothing, whatever the ledger says by then")
    func decidesOnce() async throws {
        let snapshots = InMemorySnapshotRepository()
        let model = WelcomeModel(store: store, snapshots: snapshots)
        await model.decide()
        snapshots.changeElsewhere(try ledger(movements: 1))

        await model.decide()

        #expect(model.phase == .showing)
        #expect(!store.isSeen)
    }

    @Test("a second read that ends after the first tap does not bring the welcome back")
    func ignoresLateRead() async {
        let snapshots = InMemorySnapshotRepository()
        let model = WelcomeModel(store: store, snapshots: snapshots)
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        snapshots.holdReads(until: gate)
        let late = Task { await model.decide() }
        await snapshots.waitForRead()
        model.restoreLanded()

        continuation.finish()
        await late.value

        #expect(model.phase == .over)
    }

    @Test("\"Anotar mi primer gasto\" notes it as seen at the tap, and the next open goes to Inicio")
    func endsAtTheTap() async {
        let model = await openApp()

        #expect(model.startNoting())

        #expect(model.phase == .over)
        #expect(await openApp().phase == .over)
    }

    @Test("a second quick tap opens nothing more")
    func startsOnce() async {
        let model = await openApp()
        #expect(model.startNoting())

        #expect(!model.startNoting())
    }

    @Test("closed on the welcome, the app opens on it again")
    func showsAgain() async {
        _ = await openApp()

        #expect(await openApp().phase == .showing)
    }

    @Test("a Restore that lands ends it for good, also with nothing in the file but the seed")
    func endsWithARestore() async {
        let model = await openApp()

        model.restoreLanded()

        #expect(model.phase == .over)
        #expect(await openApp(ledger: .seeded).phase == .over)
    }

    @Test("a Restore that landed as the app closed, before the note, opens on Inicio")
    func skipsAfterUnnotedRestore() async throws {
        let welcome = await openApp()
        #expect(welcome.phase == .showing)

        let model = await openApp(ledger: try ledger(movements: 5))

        #expect(model.phase == .over)
    }

    private func openApp(ledger: Ledger = .seeded) async -> WelcomeModel {
        let model = WelcomeModel(store: store, snapshots: InMemorySnapshotRepository(ledger: ledger))
        await model.decide()
        return model
    }

    /// The seed, with this many Spends.
    private func ledger(movements: Int) throws -> Ledger {
        let noon = try OccurredAt(year: 2026, month: 12, day: 14, hour: 12, minute: 0, second: 0)
        return Ledger(
            accounts: Ledger.seeded.accounts,
            categories: Ledger.seeded.categories,
            movements: try (0..<movements).map {
                Movement(
                    id: MovementID("\($0)"), type: .spend, amount: try Amount(cents: 1_800), description: "",
                    occurredAt: noon, accountID: Ledger.seeded.accounts[0].id, categoryID: nil)
            },
            loans: [], payments: [], monthlyLimits: [])
    }
}
