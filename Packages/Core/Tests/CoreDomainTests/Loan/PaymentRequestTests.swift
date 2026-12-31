import CoreDomain
import CoreTesting
import Testing

/// What "Pedirle la plata" counts. Its words are tested in `FeatureLoanTests`.
struct PaymentRequestTests {
    @Test("it asks for the Person balance, and names each Loan with something left, oldest first")
    func asksForBalance() throws {
        let request = try #require(try request(AnaLoans.both().reversed()))

        #expect(request.person.name == "Ana Torres")
        #expect(request.amount.cents == 24_500)
        #expect(request.namedLoans.map(\.id) == [LoanID("concert"), LoanID("lunch")])
        #expect(request.paid?.cents == 5_500)
    }

    @Test("a Loan paid whole is not counted, nor what was paid of it")
    func leavesPaidOut() throws {
        let paid = try LoanWithPayments.fixture("old", cents: 8_000, on: "2026-10-01", paid: [(8_000, "2026-12-13")])

        let request = try #require(try request([paid, AnaLoans.lunch()]))

        #expect(request.namedLoans.map(\.id) == [LoanID("lunch")])
        #expect(request.paid == nil)
    }

    @Test("a Loan with more paid than due is counted")
    func countsOverpaid() throws {
        let request = try #require(
            try request([
                .fixture("concert", cents: 18_000, on: "2026-11-22", paid: [(18_500, "2026-12-20")]),
                .fixture("lunch", cents: 6_500, on: "2026-12-12"),
            ]))

        #expect(request.amount.cents == 6_000)
        #expect(request.namedLoans.map(\.id) == [LoanID("concert"), LoanID("lunch")])
        #expect(request.paid?.cents == 18_500)
    }

    @Test("it names up to three Loans, and with four none", arguments: [(1, 1), (3, 3), (4, 0)])
    func namesThree(count: Int, named: Int) throws {
        let loans = try (1...count).map { try LoanWithPayments.fixture("\($0)", cents: 100, on: "2026-12-0\($0)") }

        #expect(try request(loans)?.namedLoans.count == named)
    }

    @Test("with nothing left to pay there is no message")
    func needsBalance() throws {
        #expect(try request([.fixture("a", cents: 100, on: "2026-12-01", paid: [(100, "2026-12-02")])]) == nil)
    }

    @Test("what the user borrowed is not asked for")
    func needsLent() throws {
        let borrowed = try LoanWithPayments.fixture("a", .borrowed, cents: 100, on: "2026-12-01")

        #expect(try request([borrowed], .borrowed) == nil)
    }

    private func request(
        _ loans: [LoanWithPayments], _ direction: LoanDirection = .lent
    ) throws -> PaymentRequest? {
        PaymentRequest(for: try #require(LoanLedger(loans).loans(with: PersonKey("Ana Torres"), direction)))
    }
}
