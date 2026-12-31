import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The row "Límite del mes" in `docs/product/settings.md`, "What the person sees" and its worked examples.
@Suite(.timeLimit(.minutes(1)))
struct SettingsLimitTests {
    private let fixture: LimitsFixture

    init() throws {
        fixture = try LimitsFixture()
    }

    @Test(
        "the row writes the limit in whole soles, or that there is none",
        arguments: [
            (180_000, "S/\u{00A0}1,800"), (180_050, "S/\u{00A0}1,800"), (0, "S/\u{00A0}0"), (nil, "Sin límite"),
        ] as [(Int64?, String)])
    func writesLimit(cents: Int64?, text: String) throws {
        #expect(RowReading<Amount?>.read(try cents.map { try Amount(cents: $0) }).secondLine == text)
    }

    @Test("before it is read the row has no second line")
    func startsWithNoSecondLine() {
        #expect(fixture.makeModel().limit.secondLine == nil)
    }

    @Test("the row has the limit in force in the current Month")
    func readsTheCurrentMonth() async throws {
        let model = fixture.makeModel(
            limits: fixture.makeRepository(
                try fixture.makeChange(cents: 180_000, month: 11),
                try fixture.makeChange(cents: 200_000, year: 2027, month: 1)))
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.limit != .waiting }

        #expect(model.limit == .read(try Amount(cents: 180_000)))
    }

    @Test("a limit changed on its pad is in the row")
    func followsWrite() async throws {
        let limits = fixture.makeRepository(try fixture.makeChange(cents: 180_000, month: 11))
        let model = fixture.makeModel(limits: limits)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.limit != .waiting }

        try await limits.set(try #require(MonthlyLimit(try Amount(cents: 200_000))))

        await model.wait { $0.limit.secondLine == "S/\u{00A0}2,000" }
    }

    @Test("a limit that cannot be read is said in its row and leaves the others alone")
    func failsAlone() async throws {
        let model = fixture.makeModel(limits: fixture.makeRepository(readFailure: .storageFailure))
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.limit != .waiting && $0.categories != .waiting }

        #expect(model.limit.secondLine == "No pudimos leer tu límite")
        #expect(model.categories.secondLine == "5 categorías")
    }

    @Test("a later read that fails leaves the limit, and coming back reads again")
    func readsAgainOnReturn() async throws {
        let limits = fixture.makeRepository(try fixture.makeChange(cents: 180_000, month: 11))
        let model = fixture.makeModel(limits: limits)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.limit != .waiting }
        let attempt = model.readAttempt

        limits.failReads(with: .storageFailure)
        await model.wait { $0.hasFailedRead }
        #expect(model.limit == .read(try Amount(cents: 180_000)))
        model.comeBack()

        #expect(model.readAttempt != attempt)
    }

    @Test("a new Month leaves the old limit out of the row, and reads its own", arguments: [true, false])
    func movesToTheNewMonth(isComingBack: Bool) async throws {
        // 31 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2027-01-01T04:59:00Z")
        let limits = fixture.makeRepository(
            try fixture.makeChange(cents: 180_000, month: 11),
            try fixture.makeChange(cents: 200_000, year: 2027, month: 1))
        let model = fixture.makeModel(limits: limits, clock: clock)
        let december = Task { await model.observe() }
        await model.wait { $0.limit != .waiting }
        let attempt = model.readAttempt

        try clock.move(to: "2027-01-01T05:00:00Z")
        if isComingBack { model.comeBack() } else { model.dayChanged() }

        #expect(model.limit == .waiting)
        #expect(model.readAttempt != attempt)
        december.cancel()
        await december.value
        let january = Task { await model.observe() }
        defer { january.cancel() }
        await model.wait { $0.limit != .waiting }
        #expect(model.limit == .read(try Amount(cents: 200_000)))
    }

    @Test("the limit of the old Month that arrives late is not shown in the new one")
    func ignoresLateLimit() async throws {
        let clock = try MovableClock("2027-01-01T04:59:00Z")
        let limits = fixture.makeRepository(try fixture.makeChange(cents: 180_000, month: 11))
        let accounts = InMemoryAccountRepository(accounts: [])
        let categories = CategoriesFixture().makeRepository()
        let model = fixture.makeModel(accounts: accounts, categories: categories, limits: limits, clock: clock)
        let reading = Task { await model.observe() }
        await model.wait { $0.limit != .waiting && $0.categories != .waiting && $0.accounts != .waiting }
        try clock.move(to: "2027-01-01T05:00:00Z")
        model.dayChanged()

        try await limits.set(try #require(MonthlyLimit(try Amount(cents: 200_000))))
        // Every read has to end for the test to know that nothing more arrives.
        limits.failReads(with: .storageFailure)
        accounts.failReads(with: .storageFailure)
        categories.failReads(with: .storageFailure)
        await reading.value

        #expect(model.limit == .waiting)
    }
}
