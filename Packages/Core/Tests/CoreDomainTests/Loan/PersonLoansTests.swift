import CoreDomain
import CoreTesting
import Testing

/// The page of a Person: what is left, what was given and what happened.
struct PersonLoansTests {
    @Test("Ana owes the sum of what is left, since her oldest Loan")
    func addsRemaining() throws {
        let ana = try loans(AnaLoans.both())

        #expect(ana.balance.open?.cents == 24_500)
        #expect(ana.openSince == (try .fixture("2026-11-22")))
        #expect(try progress(ana) == "5500 of 30000")
        #expect(ana.finishedAt == nil)
    }

    @Test("since is the day of the oldest Loan with something left")
    func skipsPaidLoans() throws {
        let ana = try withOldLoanPaid(on: "2026-11-09")

        #expect(ana.openSince == (try .fixture("2026-12-12")))
    }

    @Test("a Loan paid before or on the day this one began does not count", arguments: ["2026-11-09", "2026-12-12"])
    func leavesAnotherStoryOut(paidOn: String) throws {
        #expect(try progress(withOldLoanPaid(on: paidOn)) == nil)
    }

    @Test("a Loan paid after the day this one began counts")
    func countsRecentlyPaid() throws {
        #expect(try progress(withOldLoanPaid(on: "2026-12-13")) == "8000 of 20000")
    }

    @Test("with nothing paid there is no progress")
    func hasNoProgress() throws {
        #expect(try progress(loans([AnaLoans.lunch()])) == nil)
    }

    @Test("one cent left is open")
    func staysOpen() throws {
        let ana = try loans([.fixture("loan", cents: 100, on: "2026-12-01", paid: [(99, "2026-12-02")])])

        #expect(ana.balance.open?.cents == 1)
    }

    @Test("a Loan with more paid than due is paid, and its total is what was due")
    func settlesOverpaid() throws {
        let ana = try loans([.fixture("loan", cents: 1_000, on: "2026-12-01", paid: [(1_001, "2026-12-02")])])

        #expect(ana.balance.open == nil)
        #expect(ana.totalDue.cents == 1_000)
        #expect(ana.openSince == nil)
        #expect(ana.finishedAt == (try .fixture("2026-12-02")))
    }

    @Test("what happened goes from the latest")
    func listsEvents() throws {
        #expect(try events(loans(AnaLoans.both())) == ["concert-paid-1", "lunch", "concert"])
    }

    @Test("at the same date and hour a Payment goes above a Loan, then the lower id first")
    func breaksEventTies() throws {
        let noon = "2026-12-12"
        let ana = try loans([
            .fixture("loan-2", cents: 5_000, on: noon, paid: [(100, noon), (100, noon)]),
            .fixture("loan-1", cents: 5_000, on: noon),
        ])

        #expect(events(ana) == ["loan-2-paid-1", "loan-2-paid-2", "loan-1", "loan-2"])
    }

    private func loans(_ loans: [LoanWithPayments]) throws -> PersonLoans {
        try #require(LoanLedger(loans).loans(with: PersonKey("Ana Torres"), .lent))
    }

    private func withOldLoanPaid(on day: String) throws -> PersonLoans {
        try loans([.fixture("old", cents: 8_000, on: "2026-11-01", paid: [(8_000, day)]), AnaLoans.lunch()])
    }

    private func progress(_ loans: PersonLoans) throws -> String? {
        loans.progress.map { "\($0.paid.cents) of \($0.total.cents)" }
    }

    private func events(_ loans: PersonLoans) -> [String] {
        loans.events.map { event in
            switch event {
            case .loan(let loan): loan.id.rawValue
            case .payment(let payment, _): payment.id.rawValue
            }
        }
    }
}
